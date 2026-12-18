import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../estado_traslado_ui.dart';
import '../tipo_traslado_ui.dart';
import '../traslado_movilidad.dart';
import 'servicio_estado_badge.dart';
import 'servicio_ruta_info.dart';

/// Estados en los que el servicio aún no ha empezado (se resalta el borde)
const Set<EstadoTraslado> _porEmpezar = <EstadoTraslado>{
  EstadoTraslado.pendiente,
  EstadoTraslado.asignado,
  EstadoTraslado.enviado,
};

/// Tarjeta de un servicio en "Mis servicios" (diseño Stitch 03_servicios)
///
/// Hora + estado, paciente, origen/destino y movilidad. Si se pasa
/// [onCambiarEstado] y el servicio está en curso, añade la acción rápida
/// para pasar al siguiente estado sin abrir el detalle.
class ServicioCard extends StatelessWidget {
  const ServicioCard({super.key, required this.traslado, required this.onTap, this.onCambiarEstado});

  final TrasladoEntity traslado;
  final VoidCallback onTap;
  final void Function(EstadoTraslado)? onCambiarEstado;

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final bool enCurso = estado?.estaEnCurso ?? false;
    final EstadoTraslado? siguiente = (onCambiarEstado != null && enCurso) ? estado!.siguiente : null;
    final bool porEmpezar = _porEmpezar.contains(estado);

    return AppTarjeta(
      radio: 16,
      padding: EdgeInsets.zero,
      colorBorde: porEmpezar ? TipoTrasladoUi.colorDe(traslado).withValues(alpha: 0.4) : null,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(16),
            child: _Contenido(traslado: traslado, estado: estado, enCurso: enCurso, porEmpezar: porEmpezar),
          ),
          if (siguiente != null) _AccionSiguiente(estado: siguiente, onTap: () => onCambiarEstado!(siguiente)),
        ],
      ),
    );
  }
}

/// Cuerpo de la tarjeta
class _Contenido extends StatelessWidget {
  const _Contenido({required this.traslado, required this.estado, required this.enCurso, required this.porEmpezar});

  final TrasladoEntity traslado;
  final EstadoTraslado? estado;
  final bool enCurso;
  final bool porEmpezar;

  @override
  Widget build(BuildContext context) {
    final TipoTrasladoUi? tipo = TipoTrasladoUi.de(traslado);
    final Color colorHora = porEmpezar ? (tipo?.color ?? AppColors.primary) : (enCurso ? AppColors.onSurface : AppColors.onSurfaceMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                ServicioRutaInfo.textoHora(traslado),
                style: AppTextStyles.title.copyWith(
                  color: colorHora,
                  height: 26 / 20,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (tipo != null) ...<Widget>[TipoTrasladoBadge(tipo: tipo), const SizedBox(width: 6)],
            if (traslado.prioridad <= 3) ...<Widget>[const _Prioridad(), const SizedBox(width: 6)],
            ServicioEstadoBadge(estado: estado),
          ],
        ),
        ServicioRutaInfo(traslado: traslado),
        const SizedBox(height: 8),
        Text(
          (traslado.pacienteNombre ?? 'Paciente no especificado').toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: 8),
        _Parada(icon: Icons.radio_button_checked, color: AppColors.primary, texto: traslado.origenCompleto),
        const SizedBox(height: 4),
        _Parada(icon: Icons.flag_outlined, color: AppColors.secondary, texto: traslado.destinoCompleto, muted: true),
        const SizedBox(height: 10),
        _Movilidad(traslado: traslado),
      ],
    );
  }
}

/// Origen o destino en una línea
class _Parada extends StatelessWidget {
  const _Parada({required this.icon, required this.color, required this.texto, this.muted = false});

  final IconData icon;
  final Color color;
  final String? texto;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final String? t = texto;
    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            (t != null && t.trim().isNotEmpty) ? t : 'Sin especificar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w400,
              color: muted ? AppColors.onSurfaceMuted : AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Modo de traslado y acompañantes (ida/vuelta va en la etiqueta de cabecera)
class _Movilidad extends StatelessWidget {
  const _Movilidad({required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final ModoTraslado modo = ModoTraslado.de(traslado);
    final String texto = <String>[
      modo.texto,
      if (TrasladoMovilidad.acompanantes(traslado) > 0) TrasladoMovilidad.textoAcompanantes(traslado),
      if (traslado.requiereAyuda ?? false) 'Necesita ayuda',
    ].join(' · ');

    return Row(
      children: <Widget>[
        Icon(modo.icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted),
          ),
        ),
      ],
    );
  }
}

/// Marca de prioridad alta
class _Prioridad extends StatelessWidget {
  const _Prioridad();

  @override
  Widget build(BuildContext context) {
    return const Tooltip(
      message: 'Prioridad alta',
      child: Icon(Icons.priority_high_rounded, size: 20, color: AppColors.emergency, semanticLabel: 'Prioridad alta'),
    );
  }
}

/// Acción rápida inferior: pasar al siguiente estado (zona táctil de 56 px)
class _AccionSiguiente extends StatelessWidget {
  const _AccionSiguiente({required this.estado, required this.onTap});

  final EstadoTraslado estado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySoft,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(estado.icono, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  estado.accion,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
