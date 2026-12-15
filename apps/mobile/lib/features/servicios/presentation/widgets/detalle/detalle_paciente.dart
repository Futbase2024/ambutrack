import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../lista/servicios_filtro.dart';
import '../traslado_formato.dart';
import '../traslado_movilidad.dart';
import 'detalle_seccion.dart';

/// Tarjeta PACIENTE: hora de la cita, nombre y cómo viaja (edad, movilidad,
/// acompañante). Si necesita ayuda para subir/bajar se avisa debajo.
class DetallePaciente extends StatelessWidget {
  const DetallePaciente({super.key, required this.traslado, this.paciente});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  /// "09:30 · en 12 min" hoy; "12/12/2026 · 09:30" otro día
  static String _cuando(TrasladoEntity t) {
    if (!ServiciosFiltro.esDeHoy(t)) return '${TrasladoFormato.fecha(t)} · ${TrasladoFormato.hora(t)}';
    final String? relativa = TrasladoFormato.relativa(t);
    return relativa != null ? '${TrasladoFormato.hora(t)} · $relativa' : TrasladoFormato.hora(t);
  }

  @override
  Widget build(BuildContext context) {
    final ModoTraslado modo = ModoTraslado.de(traslado);
    final int acompanantes = TrasladoMovilidad.acompanantes(traslado);
    return DetalleTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Paciente',
                  style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted),
                ),
              ),
              Text(
                _cuando(traslado),
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            (traslado.pacienteNombre ?? 'No especificado').toUpperCase(),
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outline),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: _Dato(etiqueta: 'Edad', valor: paciente != null ? '${paciente!.edad} años' : '—')),
              const SizedBox(width: AppSizes.spacingSmall),
              Expanded(
                child: _Dato(etiqueta: 'Movilidad', valor: modo.texto, color: modo.esEspecial ? modo.color : null),
              ),
              const SizedBox(width: AppSizes.spacingSmall),
              Expanded(child: _Dato(etiqueta: 'Acompañante', valor: acompanantes > 0 ? 'Sí ($acompanantes)' : 'No')),
            ],
          ),
          if (traslado.requiereAyuda ?? false) ...<Widget>[
            const SizedBox(height: 12),
            const _AvisoAyuda(),
          ],
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor, this.color});

  final String etiqueta;
  final String valor;

  /// Color destacado (movilidad especial: silla, camilla...)
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 2),
        Text(
          valor,
          style: AppTextStyles.caption.copyWith(
            fontSize: 13,
            color: color ?? AppColors.onSurface,
            fontWeight: color != null ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _AvisoAyuda extends StatelessWidget {
  const _AvisoAyuda();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.people, size: 18, color: AppColors.warning),
        const SizedBox(width: AppSizes.spacingSmall),
        Expanded(
          child: Text(
            'Necesita ayuda para subir/bajar (ayudante)',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Sección DATOS DEL PACIENTE: documento, SS, historia, mutua, domicilio y email.
/// No se pinta si no hay paciente o no tiene ninguno de esos datos.
class DetalleDatosPaciente extends StatelessWidget {
  const DetalleDatosPaciente({super.key, this.paciente});

  final PacienteEntity? paciente;

  static bool _tiene(String? v) => v != null && v.trim().isNotEmpty;

  static List<_LineaDato> _lineas(PacienteEntity p) => <_LineaDato>[
        if (_tiene(p.documento)) _LineaDato(Icons.badge_outlined, '${p.tipoDocumento}: ${p.documento}'),
        if (_tiene(p.sexo)) _LineaDato(Icons.person_outline, 'Sexo: ${p.sexo}'),
        if (_tiene(p.seguridadSocial)) _LineaDato(Icons.medical_services_outlined, 'SS: ${p.seguridadSocial}'),
        if (_tiene(p.numHistoria)) _LineaDato(Icons.description_outlined, 'Historia: ${p.numHistoria}'),
        if (_tiene(p.mutuaAseguradora))
          _LineaDato(
            Icons.health_and_safety_outlined,
            _tiene(p.numPoliza)
                ? 'Mutua: ${p.mutuaAseguradora} · Póliza ${p.numPoliza}'
                : 'Mutua: ${p.mutuaAseguradora}',
          ),
        if (_tiene(p.domicilioDireccion)) _LineaDato(Icons.home_outlined, p.domicilioDireccion!),
        if (_tiene(p.email)) _LineaDato(Icons.mail_outline, p.email!),
      ];

  @override
  Widget build(BuildContext context) {
    final PacienteEntity? p = paciente;
    final List<_LineaDato> lineas = p == null ? <_LineaDato>[] : _lineas(p);
    if (lineas.isEmpty) return const SizedBox.shrink();
    return DetalleSeccion(
      icon: Icons.person_outline,
      titulo: 'Datos del paciente',
      child: Column(children: lineas),
    );
  }
}

class _LineaDato extends StatelessWidget {
  const _LineaDato(this.icon, this.texto);

  final IconData icon;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.onSurfaceMuted),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(child: Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700))),
        ],
      ),
    );
  }
}
