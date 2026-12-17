import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../taller/presentation/utils/taller_formato.dart';
import '../../../taller/presentation/widgets/taller_averia_bloque.dart';
import '../../../taller/presentation/widgets/taller_resultado.dart';
import '../cubit/jm_incidencia_detalle_cubit.dart';
import '../utils/jm_formato.dart';
import '../widgets/jm_incidencia_datos.dart';
import '../widgets/jm_incidencia_fotos.dart';
import '../widgets/jm_incidencia_gestion.dart';
import '../widgets/jm_linea_tiempo.dart';

/// Ficha a pantalla completa de una incidencia de vehículo.
///
/// Con [esMecanico] (modo Mecánico) no se puede cerrar ni cambiar el estado operativo del vehículo:
/// eso lo confirma el jefe de mantenimiento.
class JmIncidenciaDetallePage extends StatelessWidget {
  const JmIncidenciaDetallePage({super.key, required this.incidenciaId, this.esMecanico = false});

  final String incidenciaId;
  final bool esMecanico;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmIncidenciaDetalleCubit>(
      create: (_) => getIt<JmIncidenciaDetalleCubit>()..cargar(incidenciaId),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: BlocBuilder<JmIncidenciaDetalleCubit, JmIncidenciaDetalleState>(
          builder: (BuildContext context, JmIncidenciaDetalleState state) {
            final IncidenciaVehiculoEntity? i = state.incidencia;
            return Column(
              children: <Widget>[
                AppCabecera(
                  titulo: 'Incidencia',
                  acciones: <Widget>[
                    if (i != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AppBadgeEstado(estilo: estiloPrioridad(i.prioridad)),
                      ),
                  ],
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: JefaturaCargaView(
                      carga: state.carga,
                      error: state.error,
                      onReintentar: () => context.read<JmIncidenciaDetalleCubit>().cargar(incidenciaId),
                      child: _Contenido(state: state, esMecanico: esMecanico),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state, required this.esMecanico});

  final JmIncidenciaDetalleState state;
  final bool esMecanico;

  Future<bool> _asignar(BuildContext context, MecanicoTallerEntity m) async {
    final JmIncidenciaDetalleCubit cubit = context.read<JmIncidenciaDetalleCubit>();
    final bool ok = await cubit.asignar(m.id);
    if (context.mounted) {
      await resultadoTaller(
        context,
        ok: ok,
        titulo: 'Incidencia asignada',
        mensaje: 'Se ha asignado a ${m.nombre.toUpperCase()} y se le ha avisado.',
        error: cubit.state.error,
      );
    }
    return ok;
  }

  /// La reportó el usuario actual (por usuario o por su ficha de personal)
  bool _esPropia(BuildContext context, IncidenciaVehiculoEntity i) {
    final AuthState auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      return false;
    }
    return i.reportadoPor == auth.user.id || (auth.personal != null && i.reportadoPor == auth.personal!.id);
  }

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity? i = state.incidencia;
    if (i == null) {
      return const SizedBox.shrink();
    }
    final VehiculoEntity? v = state.vehiculo;
    final bool propia = _esPropia(context, i);
    final bool esJefe = esJefeTaller(rolesTaller(context));
    final bool sinCierre = propia || esMecanico;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        JmIncidenciaDatos(incidencia: i, vehiculo: v == null ? null : etiquetaVehiculo(v)),
        if (state.fotos.isNotEmpty) ...<Widget>[const SizedBox(height: 16), JmIncidenciaFotos(urls: state.fotos)],
        const SizedBox(height: 16),
        JefaturaBloque(
          titulo: 'Estado actual',
          child: AppTarjeta(
            child: JmLineaTiempo(estadoActual: i.estado, historial: state.historial),
          ),
        ),
        const SizedBox(height: 16),
        TallerAveriaBloque(
          key: ValueKey<Object?>(i.updatedAt),
          averia: i,
          esJefe: esJefe,
          onAsignar: (MecanicoTallerEntity m) => _asignar(context, m),
          onCambio: () => context.read<JmIncidenciaDetalleCubit>().cargar(i.id),
        ),
        const SizedBox(height: 16),
        JmIncidenciaAcciones(vehiculo: esMecanico ? null : v, esPropia: sinCierre),
        const SizedBox(height: 16),
        AppTarjeta(
          child: JmCierreCard(key: ValueKey<Object>(i), incidencia: i, esPropia: propia, esMecanico: esMecanico),
        ),
      ],
    );
  }
}
