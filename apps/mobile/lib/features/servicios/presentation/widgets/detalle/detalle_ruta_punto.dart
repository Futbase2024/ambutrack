import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'detalle_acciones_externas.dart';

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
    if (_tiene(c.coordenadasGps)) return c.coordenadasGps!.replaceAll(' ', '');
    final String direccion = _direccionCentro(c).join();
    return direccion.isNotEmpty ? direccion : c.nombre;
  }

  static String? _navegarDomicilio(PacienteEntity? p, String? direccion) {
    final double? lat = p?.recogidaLatitud ?? p?.domicilioLatitud;
    final double? lng = p?.recogidaLongitud ?? p?.domicilioLongitud;
    if (lat != null && lng != null) return '$lat,$lng';
    return _tiene(direccion) ? direccion : null;
  }
}

/// Fila de un punto de la ruta con botón grande "Ir" al navegador
class DetalleRutaPunto extends StatelessWidget {
  const DetalleRutaPunto({super.key, required this.punto});

  final PuntoRuta punto;

  @override
  Widget build(BuildContext context) {
    final PuntoRuta p = punto;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: p.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(p.tipo != null ? '${p.etiqueta} · ${p.tipo!.toUpperCase()}' : p.etiqueta, style: AppTextStyles.overline),
              const SizedBox(height: AppSizes.spacingXSmall),
              Text(p.nombre ?? 'No especificado', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
              for (final String d in p.detalles)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(d, style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700)),
                ),
            ],
          ),
        ),
        if (p.navegarA != null) ...<Widget>[
          const SizedBox(width: AppSizes.spacingSmall),
          _BotonIr(destino: p.navegarA!, etiqueta: p.etiqueta),
        ],
      ],
    );
  }
}

class _BotonIr extends StatelessWidget {
  const _BotonIr({required this.destino, required this.etiqueta});

  final String destino;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Navegar al ${etiqueta.toLowerCase()}',
      child: FilledButton.icon(
        onPressed: () => DetalleAccionesExternas.navegar(context, destino),
        icon: const Icon(Icons.navigation, size: 20),
        label: const Text('Ir'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.success,
          foregroundColor: Colors.white,
          minimumSize: const Size(72, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
