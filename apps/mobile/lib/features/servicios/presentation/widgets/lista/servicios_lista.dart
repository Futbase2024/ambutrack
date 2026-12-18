import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../../domain/ruta_compartida_conductor.dart';
import '../../bloc/traslados_bloc.dart';
import '../../bloc/traslados_event.dart';
import '../../bloc/traslados_state.dart';
import '../../cubit/servicios_dia_cubit.dart';
import '../card/servicio_card.dart';
import '../cambio_estado/cambio_estado_flow.dart';
import '../traslado_card_container.dart';
import 'servicios_filtro.dart';
import 'servicios_franjas.dart';
import 'servicios_skeleton.dart';
import 'servicios_vacio.dart';
import 'siguiente_parada_card.dart';
import 'ver_ruta_boton.dart';

/// Servicios del día elegido, agrupados en franjas (Mañana, Tarde…)
///
/// Los activos se actualizan en tiempo real tarjeta a tarjeta mediante
/// [TrasladoCardContainer]; los cerrados vienen de [ServiciosDiaCubit].
class ServiciosLista extends StatelessWidget {
  const ServiciosLista({super.key, required this.onReintentar});

  final VoidCallback onReintentar;

  static List<String> _idsActivos(TrasladosLoaded s) => s.traslados.map((TrasladoEntity t) => t.id).toList();

  @override
  Widget build(BuildContext context) {
    return BlocListener<TrasladosBloc, TrasladosState>(
      // Un servicio que deja de estar activo (finalizado…) pasa a la lista de cerrados
      listenWhen: (TrasladosState p, TrasladosState c) =>
          p is TrasladosLoaded && c is TrasladosLoaded && !listEquals(_idsActivos(p), _idsActivos(c)),
      listener: (BuildContext context, TrasladosState _) => context.read<ServiciosDiaCubit>().recargar(),
      child: BlocBuilder<ServiciosDiaCubit, ServiciosDiaState>(
        builder: (BuildContext context, ServiciosDiaState dia) => _ListaDelDia(dia: dia, onReintentar: onReintentar),
      ),
    );
  }
}

/// Une activos y cerrados del día y decide qué estado pintar
class _ListaDelDia extends StatelessWidget {
  const _ListaDelDia({required this.dia, required this.onReintentar});

  final ServiciosDiaState dia;
  final VoidCallback onReintentar;

  List<String> _ids(TrasladosLoaded s) =>
      ServiciosFiltro.delDia(activos: s.traslados, cerrados: dia.cerrados, dia: dia.dia)
          .map((TrasladoEntity t) => t.id)
          .toList();

  bool _debeReconstruir(TrasladosState previo, TrasladosState actual) {
    if (actual is TrasladosLoading || actual is TrasladosError) return true;
    if (actual is! TrasladosLoaded) return false; // estados transitorios
    if (previo is! TrasladosLoaded) return true;
    return !listEquals(_ids(previo), _ids(actual));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrasladosBloc, TrasladosState>(
      buildWhen: _debeReconstruir,
      builder: (BuildContext context, TrasladosState state) {
        if (state is TrasladosError) {
          return AppErrorState(message: state.message, onRetry: onReintentar);
        }
        if (state is! TrasladosLoaded) return const ServiciosSkeleton();

        final List<TrasladoEntity> traslados =
            ServiciosFiltro.delDia(activos: state.traslados, cerrados: dia.cerrados, dia: dia.dia);
        if (traslados.isEmpty && dia.cargando) return const ServiciosSkeleton();
        if (traslados.isEmpty && dia.error) {
          return AppErrorState(
            message: 'No se pudieron cargar los servicios de este día',
            onRetry: () => context.read<ServiciosDiaCubit>().recargar(),
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _refrescar(context),
          child: traslados.isEmpty
              ? _Vacio(dia: dia, onActualizar: () => _refrescar(context))
              : _Contenido(traslados: traslados, dia: dia),
        );
      },
    );
  }

  /// Espera a que llegue la lista nueva (o 5 s) en lugar de un retardo fijo
  static Future<void> _refrescar(BuildContext context) async {
    final TrasladosBloc bloc = context.read<TrasladosBloc>();
    final ServiciosDiaCubit cubit = context.read<ServiciosDiaCubit>();
    final Future<void> fin = bloc.stream
        .firstWhere((TrasladosState s) => s is TrasladosLoaded)
        .timeout(const Duration(seconds: 5), onTimeout: () => bloc.state);
    bloc.add(const RefrescarTraslados());
    await Future.wait(<Future<void>>[fin, cubit.recargar()]);
  }
}

/// Lista desplazable con el aviso de "desliza" y las franjas
class _Contenido extends StatelessWidget {
  const _Contenido({required this.traslados, required this.dia});

  final List<TrasladoEntity> traslados;
  final ServiciosDiaState dia;

  @override
  Widget build(BuildContext context) {
    // Ruta compartida: sus traslados van arriba en el orden de paradas y fuera de las franjas
    final RutaCompartidaConductor ruta = RutaCompartidaConductor.de(traslados);
    final Set<String> enRuta = ruta.traslados.map((TrasladoEntity t) => t.id).toSet();
    final Map<FranjaServicio, List<TrasladoEntity>> franjas =
        FranjaServicio.agrupar(traslados.where((TrasladoEntity t) => !enRuta.contains(t.id)).toList());
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        const _AvisoDeslizar(),
        const SizedBox(height: 16),
        if (!ruta.vacia) ...<Widget>[
          if (dia.esHoy) ...<Widget>[SiguienteParadaCard(traslados: ruta.traslados), const SizedBox(height: 12)],
          VerRutaBoton(dia: dia.dia),
          const SizedBox(height: 24),
          _SeccionFranja(titulo: 'Ruta compartida', traslados: ruta.traslados, accionRapida: dia.esHoy),
        ],
        for (final MapEntry<FranjaServicio, List<TrasladoEntity>> f in franjas.entries)
          _SeccionFranja(titulo: f.key.titulo, traslados: f.value, accionRapida: dia.esHoy),
      ],
    );
  }
}

/// Día sin servicios: estado vacío centrado, desplazable para pull-to-refresh
class _Vacio extends StatelessWidget {
  const _Vacio({required this.dia, required this.onActualizar});

  final ServiciosDiaState dia;
  final Future<void> Function() onActualizar;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: ServiciosVacio(
              esHoy: dia.esHoy,
              onActualizar: onActualizar,
              onVolverHoy: () => context.read<ServiciosDiaCubit>().seleccionar(dia.hoy),
            ),
          ),
        ),
      ),
    );
  }
}

/// Indicador discreto de pull-to-refresh
class _AvisoDeslizar extends StatelessWidget {
  const _AvisoDeslizar();

  @override
  Widget build(BuildContext context) {
    final TextStyle estilo = AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const Icon(Icons.refresh_rounded, size: 16, color: AppColors.onSurfaceMuted),
        const SizedBox(width: 6),
        Text('Desliza hacia abajo para actualizar', style: estilo),
      ],
    );
  }
}

/// Título de la franja con su contador y sus tarjetas
class _SeccionFranja extends StatelessWidget {
  const _SeccionFranja({required this.titulo, required this.traslados, required this.accionRapida});

  final String titulo;
  final List<TrasladoEntity> traslados;

  /// Solo los servicios de hoy permiten cambiar de estado desde la lista
  final bool accionRapida;

  @override
  Widget build(BuildContext context) {
    final int n = traslados.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface))),
              Text(
                '$n servicio${n == 1 ? '' : 's'}',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
          for (final TrasladoEntity t in traslados) ...<Widget>[
            const SizedBox(height: 12),
            _ItemServicio(traslado: t, accionRapida: accionRapida),
          ],
        ],
      ),
    );
  }
}

/// Tarjeta de un servicio: los activos se refrescan solos en tiempo real
class _ItemServicio extends StatelessWidget {
  const _ItemServicio({required this.traslado, required this.accionRapida});

  final TrasladoEntity traslado;
  final bool accionRapida;

  /// Versión más reciente del traslado (la del stream si sigue activo)
  TrasladoEntity _actual(BuildContext context) {
    final TrasladosState s = context.read<TrasladosBloc>().state;
    return (s is TrasladosLoaded ? s.getTrasladoById(traslado.id) : null) ?? traslado;
  }

  Future<void> _abrir(BuildContext context) async {
    final TrasladosBloc bloc = context.read<TrasladosBloc>();
    final ServiciosDiaCubit cubit = context.read<ServiciosDiaCubit>();
    await context.push('/servicios/${traslado.id}', extra: _actual(context));
    // Al volver se refresca (el detalle usa su propio BLoC)
    if (!bloc.isClosed) bloc.add(const RefrescarTraslados());
    if (!cubit.isClosed) await cubit.recargar();
  }

  @override
  Widget build(BuildContext context) {
    if (!ServiciosFiltro.estaEnCurso(traslado)) {
      return ServicioCard(traslado: traslado, onTap: () => _abrir(context));
    }
    return TrasladoCardContainer(
      trasladoId: traslado.id,
      onTap: () => _abrir(context),
      onCambiarEstado: accionRapida
          ? (EstadoTraslado nuevo) => CambioEstadoFlow.ejecutar(context, traslado: _actual(context), nuevoEstado: nuevo)
          : null,
    );
  }
}
