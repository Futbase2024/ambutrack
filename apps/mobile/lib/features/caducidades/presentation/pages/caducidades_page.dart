import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../checklist_ambulancia/presentation/cubit/vehiculo_asignado_cubit.dart';
import '../../../checklist_ambulancia/presentation/widgets/cargando_mensaje_view.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import '../bloc/caducidades_state.dart';
import '../widgets/caducidad_vista.dart';
import '../widgets/caducidades_loaded_view.dart';
import '../widgets/lista/caducidades_cabecera.dart';

/// Caducidades del material sanitario de la ambulancia asignada
///
/// La resolución del vehículo la hace [VehiculoAsignadoCubit].
class CaducidadesPage extends StatelessWidget {
  const CaducidadesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VehiculoAsignadoCubit>(
      create: (BuildContext ctx) {
        final AuthState authState = ctx.read<AuthBloc>().state;
        final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;
        return VehiculoAsignadoCubit(repository: getIt())..buscar(personalId);
      },
      child: BlocBuilder<VehiculoAsignadoCubit, VehiculoAsignadoState>(
        builder: (BuildContext context, VehiculoAsignadoState state) => switch (state) {
          VehiculoAsignadoBuscando() => const _Estructura(cabecera: CaducidadesCabecera(), cuerpo: AppListSkeleton()),
          VehiculoAsignadoResuelto(vehiculoId: null) => const _Estructura(
              cabecera: CaducidadesCabecera(),
              cuerpo: AppEmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'Sin vehículo asignado',
                message: 'No tienes un vehículo asignado para hoy. Contacta con tu coordinador.',
              ),
            ),
          VehiculoAsignadoResuelto(:final String vehiculoId) => BlocProvider<CaducidadesBloc>(
              create: (_) => getIt<CaducidadesBloc>()..add(CaducidadesEvent.started(vehiculoId: vehiculoId)),
              child: const _CaducidadesView(),
            ),
        },
      ),
    );
  }
}

/// Cabecera fija + cuerpo con SafeArea inferior
class _Estructura extends StatelessWidget {
  const _Estructura({required this.cabecera, required this.cuerpo});

  final Widget cabecera;
  final Widget cuerpo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          cabecera,
          Expanded(child: SafeArea(top: false, child: cuerpo)),
        ],
      ),
    );
  }
}

class _CaducidadesView extends StatefulWidget {
  const _CaducidadesView();

  @override
  State<_CaducidadesView> createState() => _CaducidadesViewState();
}

class _CaducidadesViewState extends State<_CaducidadesView> {
  String _busqueda = '';
  GrupoCaducidad? _filtro;

  /// Última matrícula conocida: se mantiene durante recargas y acciones
  String? _matricula;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CaducidadesBloc, CaducidadesState>(
      listener: _onEstado,
      builder: (BuildContext context, CaducidadesState state) {
        final List<StockVehiculoEntity> items = state.maybeWhen(
          loaded: (items, vehiculoId, filtro, total, ok, proximos, criticos, caducados, refresh) => items,
          orElse: () => const <StockVehiculoEntity>[],
        );
        if (items.isNotEmpty) _matricula = items.first.matricula;
        return _Estructura(
          cabecera: CaducidadesCabecera(
            matricula: _matricula,
            onBuscar: (String texto) => setState(() => _busqueda = texto),
            onSolicitudes: () => context.pushNamed('caducidades-solicitudes'),
          ),
          cuerpo: _Cuerpo(
            state: state,
            busqueda: _busqueda,
            filtro: _filtro,
            onFiltro: (GrupoCaducidad? grupo) => setState(() => _filtro = grupo),
          ),
        );
      },
    );
  }

  /// Muestra el resultado de las acciones con diálogos profesionales
  void _onEstado(BuildContext context, CaducidadesState state) {
    state.maybeWhen(
      accionExitosa: (mensaje, vehiculoId) => showProfessionalResultDialog(
        context,
        title: 'Éxito',
        message: mensaje,
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
        onClose: () {
          if (vehiculoId != null) {
            context.read<CaducidadesBloc>().add(CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId));
          }
        },
      ),
      error: (mensaje, vehiculoId) => showProfessionalResultDialog(
        context,
        title: 'Error',
        message: mensaje,
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      ),
      orElse: () {},
    );
  }
}

/// Cuerpo según el estado del BLoC
class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.state, required this.busqueda, required this.filtro, required this.onFiltro});

  final CaducidadesState state;
  final String busqueda;
  final GrupoCaducidad? filtro;
  final ValueChanged<GrupoCaducidad?> onFiltro;

  @override
  Widget build(BuildContext context) {
    return state.when(
      initial: () => const AppListSkeleton(),
      loading: () => const AppListSkeleton(),
      loaded: (items, vehiculoId, filtroBloc, total, ok, proximos, criticos, caducados, refresh) =>
          CaducidadesLoadedView(
        items: items,
        vehiculoId: vehiculoId,
        busqueda: busqueda,
        filtro: filtro,
        onFiltro: onFiltro,
      ),
      procesando: (mensaje) => CargandoMensajeView(mensaje: mensaje),
      accionExitosa: (mensaje, vehiculoId) => const AppListSkeleton(),
      error: (mensaje, vehiculoId) => AppErrorState(
        title: 'Error al cargar caducidades',
        message: mensaje,
        onRetry: vehiculoId == null
            ? null
            : () => context.read<CaducidadesBloc>().add(CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId)),
      ),
    );
  }
}
