import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Datos ya resueltos de un extremo de la ruta (origen o destino)
class PuntoRuta {
  const PuntoRuta({
    required this.etiqueta,
    required this.color,
    this.tipo,
    this.nombre,
    this.detalles = const <String>[],
    this.navegarA,
  });

  /// Construye el punto a partir de lo guardado en el traslado
  factory PuntoRuta.desde({
    required String etiqueta,
    required Color color,
    required String? tipo,
    required String? valor,
    String? ubicacionCentro,
    CentroHospitalarioEntity? centro,
    PacienteEntity? paciente,
  }) {
    final bool esCentro = tipo == 'centro_hospitalario';
    final bool esDomicilioPaciente = tipo == 'domicilio_paciente';
    final List<String> detalles = <String>[
      if (esCentro && centro != null) ..._direccionCentro(centro),
      if (_tiene(ubicacionCentro)) 'Ubicación: ${ubicacionCentro!.trim()}',
      if (esDomicilioPaciente && paciente != null) ..._detallesDomicilio(paciente, valor),
    ];
    return PuntoRuta(
      etiqueta: etiqueta,
      color: color,
      tipo: _tipos[tipo],
      nombre: valor,
      detalles: detalles,
      navegarA: esCentro ? _navegarCentro(centro, valor) : _navegarDomicilio(esDomicilioPaciente ? paciente : null, valor),
    );
  }

  final String etiqueta;
  final Color color;

  /// "Domicilio del paciente", "Centro hospitalario"...
  final String? tipo;

  /// Dirección (domicilio) o nombre del centro
  final String? nombre;

  /// Dirección real del centro, planta, piso/puerta, indicaciones...
  final List<String> detalles;

  /// Texto o "lat,lng" que se manda al navegador
  final String? navegarA;

  static const Map<String, String> _tipos = <String, String>{
    'domicilio_paciente': 'Domicilio del paciente',
    'otro_domicilio': 'Otro domicilio',
    'centro_hospitalario': 'Centro hospitalario',
  };

  static bool _tiene(String? v) => v != null && v.trim().isNotEmpty;

  static List<String> _direccionCentro(CentroHospitalarioEntity c) {
    final String direccion = <String?>[c.direccion, c.localidadNombre].where(_tiene).join(', ');
    return <String>[if (direccion.isNotEmpty) direccion];
  }

  static List<String> _detallesDomicilio(PacienteEntity p, String? direccion) {
    final String pisoPuerta = <String>[
      if (_tiene(p.recogidaPiso ?? p.domicilioPiso)) 'Piso ${p.recogidaPiso ?? p.domicilioPiso}',
      if (_tiene(p.recogidaPuerta ?? p.domicilioPuerta)) 'Puerta ${p.recogidaPuerta ?? p.domicilioPuerta}',
    ].join(' · ');
    final String? info = p.recogidaInformacionAdicional?.trim();
    final bool infoUtil = _tiene(info) && info!.toUpperCase() != (direccion ?? '').trim().toUpperCase();
    return <String>[if (pisoPuerta.isNotEmpty) pisoPuerta, if (infoUtil) 'Indicaciones: $info'];
  }

  static String? _navegarCentro(CentroHospitalarioEntity? c, String? nombre) {
    if (c == null) return _tiene(nombre) ? nombre : null;
    final String? gps = _gpsCentro(c.coordenadasGps);
    if (gps != null) return gps;
    final String direccion = _direccionCentro(c).join();
    return direccion.isNotEmpty ? direccion : c.nombre;
  }

  /// `coordenadas_gps` es un `point` de Postgres y llega como "(lng,lat)"
  /// (x = longitud, y = latitud). Sin paréntesis se asume texto "lat,lng".
  /// Devuelve siempre "lat,lng", o null si no es un par de números.
  static String? _gpsCentro(String? valor) {
    if (!_tiene(valor)) return null;
    final String limpio = valor!.replaceAll(' ', '');
    final bool esPoint = limpio.startsWith('(') && limpio.endsWith(')');
    final List<String> partes = (esPoint ? limpio.substring(1, limpio.length - 1) : limpio).split(',');
    if (partes.length != 2) return null;
    final double? a = double.tryParse(partes[0]);
    final double? b = double.tryParse(partes[1]);
    if (a == null || b == null) return null;
    return esPoint ? '$b,$a' : '$a,$b';
  }

  static String? _navegarDomicilio(PacienteEntity? p, String? direccion) {
    final double? lat = p?.recogidaLatitud ?? p?.domicilioLatitud;
    final double? lng = p?.recogidaLongitud ?? p?.domicilioLongitud;
    if (lat != null && lng != null) return '$lat,$lng';
    return _tiene(direccion) ? direccion : null;
  }
}

/// Fila de un punto de la ruta (icono en círculo suave + etiqueta + dirección).
/// Tocarla abre el navegador hacia ese punto.
class DetalleRutaPunto extends StatelessWidget {
  const DetalleRutaPunto({super.key, required this.punto, required this.icon, this.onNavegar});

  final PuntoRuta punto;
  final IconData icon;
  final VoidCallback? onNavegar;

  @override
  Widget build(BuildContext context) {
    final PuntoRuta p = punto;
    return InkWell(
      onTap: onNavegar,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(color: p.color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: p.color),
            ),
            const SizedBox(width: 12),
            Expanded(child: _Textos(punto: p)),
          ],
        ),
      ),
    );
  }
}

class _Textos extends StatelessWidget {
  const _Textos({required this.punto});

  final PuntoRuta punto;

  @override
  Widget build(BuildContext context) {
    final PuntoRuta p = punto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          p.tipo != null ? '${p.etiqueta} · ${p.tipo}' : p.etiqueta,
          style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
        ),
        const SizedBox(height: 2),
        Text(p.nombre ?? 'No especificado', style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
        for (final String d in p.detalles)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(d, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          ),
      ],
    );
  }
}
