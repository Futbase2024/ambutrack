import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/loading/app_skeleton.dart';
import '../../../servicios/presentation/bloc/traslados_bloc.dart';
import '../../../servicios/presentation/bloc/traslados_event.dart';
import '../../../servicios/presentation/bloc/traslados_state.dart';
import '../../../servicios/presentation/widgets/aviso_traslado_otro_dia.dart';
import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import '../../../servicios/presentation/widgets/traslado_movilidad.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta destacada con el siguiente servicio asignado al técnico
class HomeProximoServicio extends StatelessWidget {
  const HomeProximoServicio({super.key, required this.idConductor});

  final String idConductor;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TrasladosBloc>(
      // Carga + Realtime: asignaciones, desasignaciones y anulaciones se reflejan al instante
      create: (_) => getIt<TrasladosBloc>()..add(IniciarStreamEventos(idConductor)),
      child: BlocBuilder<TrasladosBloc, TrasladosState>(
        // Los estados transitorios (asignado, desasignado, avisos) no deben pintar el esqueleto
        buildWhen: (_, TrasladosState c) => c is TrasladosLoaded || c is TrasladosLoading || c is TrasladosError,
        builder: (BuildContext context, TrasladosState state) {
          if (state is TrasladosLoaded) {
            final List<TrasladoEntity> pendientes = ServiciosFiltro.proximosParaInicio(state.traslados);
            if (pendientes.isEmpty) {
              return const _SinServicios();
            }
            return _ServicioCard(traslado: pendientes.first);
          }
          if (state is TrasladosError) {
            return const _SinServicios(mensaje: 'No se pudieron cargar los servicios');
          }
          return const _ServicioSkeleton();
        },
      ),
    );
  }
}

/// Estados en los que el servicio ya está en marcha
const Set<EstadoTraslado> _enMarcha = <EstadoTraslado>{
  EstadoTraslado.enOrigen,
  EstadoTraslado.saliendoOrigen,
  EstadoTraslado.enTransito,
  EstadoTraslado.enDestino,
};

/// Siguiente servicio: hora, movilidad, paciente, trayecto y acción
class _ServicioCard extends StatelessWidget {
  const _ServicioCard({required this.traslado});

  final TrasladoEntity traslado;

  void _abrir(BuildContext context) => context.push('/servicios/${traslado.id}', extra: traslado);

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final bool enMarcha = _enMarcha.contains(estado);
    final String paciente = traslado.pacienteNombre ?? traslado.codigo ?? 'Servicio';

    return AppTarjeta(
      destacada: true,
      onTap: () => _abrir(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Cabecera(estado: estado, enMarcha: enMarcha),
          const SizedBox(height: 12),
          _HoraYMovilidad(traslado: traslado),
          if (!ServiciosFiltro.esDeHoy(traslado)) ...<Widget>[
            const SizedBox(height: 10),
            AvisoTrasladoOtroDia(traslado: traslado),
          ],
          const SizedBox(height: 12),
          Text(
            paciente.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface, height: 26 / 20),
          ),
          const SizedBox(height: 4),
          _Trayecto(origen: traslado.origenCompleto, destino: traslado.destinoCompleto),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _abrir(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              textStyle: AppTextStyles.subtitle,
            ),
            icon: Icon(enMarcha ? Icons.arrow_forward_rounded : Icons.play_arrow_rounded, size: 20),
            label: Text(enMarcha ? 'Continuar servicio' : 'Iniciar servicio'),
          ),
        ],
      ),
    );
  }
}

/// "SIGUIENTE SERVICIO" + estado actual
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.estado, required this.enMarcha});

  final EstadoTraslado? estado;
  final bool enMarcha;

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = this.estado;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            enMarcha ? 'SERVICIO EN CURSO' : 'SIGUIENTE SERVICIO',
            style: AppTextStyles.subtitle.copyWith(color: AppColors.primary, letterSpacing: 0.4),
          ),
        ),
        if (estado != null) _Pill(texto: estado.label, fondo: AppColors.primarySoft, color: AppColors.primary),
      ],
    );
  }
}

/// Hora programada grande + modo de traslado
class _HoraYMovilidad extends StatelessWidget {
  const _HoraYMovilidad({required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final DateTime? hora = traslado.horaProgramada;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            hora != null ? DateFormat('HH:mm').format(hora.toLocal()) : '--:--',
            style: AppTextStyles.headline.copyWith(
              fontSize: 24,
              color: AppColors.primary,
              letterSpacing: -0.3,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
        _MovilidadPill(modo: ModoTraslado.de(traslado)),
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
        const Icon(Icons.route_rounded, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${_o(origen)} → ${_o(destino)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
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
      padding: EdgeInsets.symmetric(horizontal: icon != null ? 10 : 12, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
          ],
          Text(texto, style: AppTextStyles.caption.copyWith(fontSize: 13, color: color)),
        ],
      ),
    );
  }
}

/// Cómo viaja el paciente (silla, camilla, sentado…)
class _MovilidadPill extends StatelessWidget {
  const _MovilidadPill({required this.modo});

  final ModoTraslado modo;

  @override
  Widget build(BuildContext context) {
    return _Pill(texto: modo.texto, icon: modo.icon, fondo: AppColors.surfaceSubtle, color: AppColors.onSurface);
  }
}

/// Estado sin servicios pendientes
class _SinServicios extends StatelessWidget {
  const _SinServicios({this.mensaje = 'No tienes servicios pendientes'});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: () => context.go('/servicios'),
      child: Row(
        children: <Widget>[
          const Icon(Icons.event_available_outlined, size: 24, color: AppColors.onSurfaceMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(mensaje, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
        ],
      ),
    );
  }
}

/// Esqueleto mientras se cargan los servicios
class _ServicioSkeleton extends StatelessWidget {
  const _ServicioSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppSkeleton(width: 160, height: 18),
          SizedBox(height: 16),
          AppSkeleton(width: 90, height: 26),
          SizedBox(height: 14),
          AppSkeleton(width: 200, height: 20),
          SizedBox(height: 10),
          AppSkeleton(height: 14),
          SizedBox(height: 16),
          AppSkeleton(height: 48, radius: 10),
        ],
      ),
    );
  }
}
