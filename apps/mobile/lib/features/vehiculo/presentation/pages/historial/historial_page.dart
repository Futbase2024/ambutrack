import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../../domain/historial/evento_historial.dart';
import '../../bloc/historial/historial_vehiculo_cubit.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../../widgets/historial/historial_cabecera.dart';
import '../../widgets/historial/historial_evento_tile.dart';

/// Historial del vehículo asignado: línea de tiempo con checklists,
/// revisiones, ITV, averías y reparaciones, filtrable por tipo
class HistorialPage extends StatelessWidget {
  const HistorialPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<VehiculoAsignadoBloc>(
          create: (_) => getIt<VehiculoAsignadoBloc>()..add(const LoadVehiculoAsignado()),
        ),
        BlocProvider<HistorialVehiculoCubit>(create: (_) => getIt<HistorialVehiculoCubit>()),
      ],
      child: const _HistorialView(),
    );
  }
}

class _HistorialView extends StatefulWidget {
  const _HistorialView();

  @override
  State<_HistorialView> createState() => _HistorialViewState();
}

class _HistorialViewState extends State<_HistorialView> {
  TipoEventoHistorial? _filtro;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VehiculoAsignadoBloc, VehiculoAsignadoState>(
      listener: (BuildContext context, VehiculoAsignadoState state) {
        if (state is VehiculoAsignadoLoaded) context.read<HistorialVehiculoCubit>().cargar(state.vehiculo.id);
      },
      builder: (BuildContext context, VehiculoAsignadoState vehiculoState) {
        final VehiculoEntity? vehiculo = vehiculoState is VehiculoAsignadoLoaded ? vehiculoState.vehiculo : null;
        return Scaffold(
          backgroundColor: AppColors.surface,
          body: Column(
            children: <Widget>[
              HistorialCabecera(
                subtitulo: vehiculo == null ? null : _subtitulo(vehiculo),
                filtro: _filtro,
                onFiltro: (TipoEventoHistorial? tipo) => setState(() => _filtro = tipo),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: _Cuerpo(vehiculoState: vehiculoState, vehiculo: vehiculo, filtro: _filtro),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _subtitulo(VehiculoEntity v) {
    final String modelo = '${v.marca} ${v.modelo}'.trim();
    return modelo.isEmpty ? v.matricula : '${v.matricula} · $modelo';
  }
}

/// Cuerpo según el estado del vehículo y del historial
class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.vehiculoState, required this.vehiculo, required this.filtro});

  final VehiculoAsignadoState vehiculoState;
  final VehiculoEntity? vehiculo;
  final TipoEventoHistorial? filtro;

  @override
  Widget build(BuildContext context) {
    final VehiculoAsignadoState estado = vehiculoState;
    final VehiculoEntity? v = vehiculo;
    if (estado is VehiculoAsignadoError || estado is VehiculoAsignadoEmpty) {
      return AppErrorState(
        message: estado is VehiculoAsignadoError ? estado.message : 'No tienes un vehículo asignado hoy',
        onRetry: () => context.read<VehiculoAsignadoBloc>().add(const RefreshVehiculoAsignado()),
      );
    }
    if (v == null) return const AppListSkeleton();

    return BlocBuilder<HistorialVehiculoCubit, HistorialVehiculoState>(
      builder: (BuildContext context, HistorialVehiculoState state) => switch (state) {
        HistorialVehiculoCargando() => const AppListSkeleton(),
        HistorialVehiculoError(:final String mensaje) => AppErrorState(
            message: mensaje,
            onRetry: () => context.read<HistorialVehiculoCubit>().cargar(v.id),
          ),
        HistorialVehiculoCargado(:final List<EventoHistorial> eventos) => _Linea(
            eventos: filtro == null ? eventos : eventos.where((EventoHistorial e) => e.tipo == filtro).toList(),
            filtro: filtro,
            onRefrescar: () => context.read<HistorialVehiculoCubit>().cargar(v.id),
          ),
      },
    );
  }
}

/// Línea de tiempo con pull-to-refresh, o estado vacío
class _Linea extends StatelessWidget {
  const _Linea({required this.eventos, required this.filtro, required this.onRefrescar});

  final List<EventoHistorial> eventos;
  final TipoEventoHistorial? filtro;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    final TipoEventoHistorial? tipo = filtro;
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: eventos.isEmpty
          ? AppEmptyState(
              icon: Icons.history,
              title: tipo == null ? 'Sin historial' : 'Sin eventos de ${tipo.etiqueta.toLowerCase()}',
              message: tipo == null
                  ? 'Este vehículo aún no tiene checklists, revisiones ni averías registradas'
                  : 'No hay eventos de este tipo en el historial',
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              itemCount: eventos.length,
              itemBuilder: (BuildContext context, int i) => HistorialEventoTile(
                evento: eventos[i],
                esPrimero: i == 0,
                esUltimo: i == eventos.length - 1,
              ),
            ),
    );
  }
}
