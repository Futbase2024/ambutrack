import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../servicios/presentation/widgets/aviso_traslado_otro_dia.dart';
import '../../../servicios/presentation/widgets/card/servicio_ruta_info.dart';
import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import '../../../servicios/presentation/widgets/tipo_traslado_ui.dart';
import '../../../servicios/presentation/widgets/traslado_movilidad.dart';
import '../../domain/siguiente_accion.dart';
import 'home_servicio_accion.dart';
import 'home_servicio_progreso.dart';
import 'home_sugerencia_linea.dart';

/// Estados en los que el servicio ya está en marcha
const Set<EstadoTraslado> _enMarcha = <EstadoTraslado>{
  EstadoTraslado.enOrigen,
  EstadoTraslado.saliendoOrigen,
  EstadoTraslado.enTransito,
  EstadoTraslado.enDestino,
};

/// Servicio activo en inicio: hora, movilidad, paciente, trayecto, progreso y
/// deslizador para pasar al siguiente estado sin entrar al detalle
class HomeServicioCard extends StatelessWidget {
  const HomeServicioCard({
    super.key,
    required this.traslado,
    required this.numero,
    required this.total,
    this.sugerencia,
  });

  final TrasladoEntity traslado;
  final int numero;
  final int total;

  /// Si es la siguiente acción sugerida: motivo y hora objetivo
  final SugerenciaAccion? sugerencia;

  void _abrir(BuildContext context) => context.push('/servicios/${traslado.id}', extra: traslado);

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final String paciente = traslado.pacienteNombre ?? traslado.codigo ?? 'Servicio';

    return AppTarjeta(
      destacada: true,
      colorBorde: TipoTrasladoUi.colorDe(traslado),
      padding: const EdgeInsets.all(12),
      onTap: () => _abrir(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Cabecera(
            traslado: traslado,
            estado: estado,
            enMarcha: _enMarcha.contains(estado),
            numero: numero,
            total: total,
            sugerida: sugerencia != null,
          ),
          ServicioRutaInfo(traslado: traslado),
          if (!ServiciosFiltro.esDeHoy(traslado)) ...<Widget>[
            const SizedBox(height: 8),
            AvisoTrasladoOtroDia(traslado: traslado),
          ],
          const SizedBox(height: 8),
          _PacienteYMovilidad(paciente: paciente, modo: ModoTraslado.de(traslado)),
          const SizedBox(height: 2),
          _Trayecto(origen: traslado.origenCompleto, destino: traslado.destinoCompleto),
          const SizedBox(height: 8),
          HomeServicioProgreso(estado: estado, conTexto: sugerencia == null),
          if (sugerencia != null) ...<Widget>[
            const SizedBox(height: 6),
            HomeSugerenciaLinea(sugerencia: sugerencia!),
          ],
          const SizedBox(height: 8),
          HomeServicioAccion(traslado: traslado, onAbrir: () => _abrir(context)),
        ],
      ),
    );
  }
}

/// Hora + "X DE N" (o "EN CURSO" / ruta compartida) + estado actual.
/// En ruta compartida la hora es la recogida estimada.
class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.traslado,
    required this.estado,
    required this.enMarcha,
    required this.numero,
    required this.total,
    required this.sugerida,
  });

  final TrasladoEntity traslado;
  final EstadoTraslado? estado;
  final bool enMarcha;
  final int numero;
  final int total;
  final bool sugerida;

  String get _titulo {
    if (sugerida) return 'SIGUIENTE ACCIÓN';
    if (enMarcha) return 'EN CURSO';
    if (traslado.enRutaCompartida) return 'RECOGIDA ESTIMADA';
    return (numero == 1) ? 'SIGUIENTE' : '$numero DE $total';
  }

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = this.estado;
    final TipoTrasladoUi? tipo = TipoTrasladoUi.de(traslado);
    final Color acento = tipo?.color ?? AppColors.primary;
    return Row(
      children: <Widget>[
        Text(
          ServicioRutaInfo.textoHora(traslado),
          style: AppTextStyles.headline.copyWith(
            fontSize: 20,
            color: acento,
            letterSpacing: -0.3,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 10),
        if (tipo != null) ...<Widget>[TipoTrasladoBadge(tipo: tipo), const SizedBox(width: 8)],
        Expanded(
          child: Text(
            _titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: acento, letterSpacing: 0.4),
          ),
        ),
        if (estado != null) _Pill(texto: estado.label, fondo: AppColors.primarySoft, color: AppColors.primary),
      ],
    );
  }
}

/// Paciente en una línea + icono de movilidad
class _PacienteYMovilidad extends StatelessWidget {
  const _PacienteYMovilidad({required this.paciente, required this.modo});

  final String paciente;
  final ModoTraslado modo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            paciente.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
          ),
        ),
        const SizedBox(width: 8),
        _Pill(texto: modo.texto, icon: modo.icon, fondo: AppColors.surfaceSubtle, color: AppColors.onSurface),
      ],
    );
  }
}

/// Origen → destino en una línea
class _Trayecto extends StatelessWidget {
  const _Trayecto({required this.origen, required this.destino});

  final String? origen;
  final String? destino;

  static String _o(String? t) => (t != null && t.trim().isNotEmpty) ? t : 'Sin especificar';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.route_rounded, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${_o(origen)} → ${_o(destino)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ),
      ],
    );
  }
}

/// Badge tipo pill ajustado al texto
class _Pill extends StatelessWidget {
  const _Pill({required this.texto, required this.fondo, required this.color, this.icon});

  final String texto;
  final Color fondo;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: icon != null ? 8 : 10, vertical: 3),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 4),
          ],
          Text(texto, style: AppTextStyles.caption.copyWith(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
