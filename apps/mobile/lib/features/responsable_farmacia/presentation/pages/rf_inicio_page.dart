import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_cabecera_inicio.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../cubit/rf_inicio_cubit.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../widgets/rf_inicio_flota.dart';
import '../widgets/rf_inicio_secciones.dart';
import '../widgets/rf_solicitudes_recientes.dart';

/// Inicio del modo Responsable de Farmacia y Material
class RfInicioPage extends StatelessWidget {
  const RfInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<RfInicioCubit>(create: (_) => getIt<RfInicioCubit>()..cargar()),
        // Solicitudes pendientes y hoja "Preparar" desde el Inicio
        BlocProvider<RfSolicitudesCubit>(create: (_) => getIt<RfSolicitudesCubit>()..cargar()),
      ],
      child: const _RfInicioView(),
    );
  }
}

class _RfInicioView extends StatelessWidget {
  const _RfInicioView();

  Future<void> _recargar(BuildContext context) =>
      Future.wait<void>(<Future<void>>[
        context.read<RfInicioCubit>().cargar(),
        context.read<RfSolicitudesCubit>().cargar(),
      ]);

  @override
  Widget build(BuildContext context) {
    return BlocListener<RfSolicitudesCubit, RfSolicitudesState>(
      // Al preparar se reserva stock: las alertas del almacén cambian
      listenWhen: (RfSolicitudesState a, RfSolicitudesState b) => a.procesando && !b.procesando,
      listener: (BuildContext context, _) => context.read<RfInicioCubit>().cargar(),
      child: ColoredBox(
        color: AppColors.surface,
        child: Column(
          children: <Widget>[
            const JefaturaCabeceraInicio(etiqueta: 'Farmacia y Material', acciones: <Widget>[SelectorModoChip()]),
            Expanded(
              child: BlocBuilder<RfInicioCubit, RfInicioState>(
                builder: (BuildContext context, RfInicioState state) {
                  final bool hayDatos = state.carga == CargaJefatura.listo || state.lineas.isNotEmpty;
                  return JefaturaCargaView(
                    carga: hayDatos ? CargaJefatura.listo : state.carga,
                    error: state.error,
                    onReintentar: () => _recargar(context),
                    child: RefreshIndicator(
                      onRefresh: () => _recargar(context),
                      color: AppColors.primary,
                      child: _Contenido(state: state),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final RfInicioState state;

  @override
  Widget build(BuildContext context) {
    final int pendientes = context.select(
      (RfSolicitudesCubit c) => c.state.grupos(RfPestanaSolicitudes.pendientes).length,
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        RfIndicadoresInicio(state: state, pendientes: pendientes),
        const SizedBox(height: 24),
        const RfSolicitudesRecientesSeccion(),
        const SizedBox(height: 24),
        RfAlertasAlmacenSeccion(alertas: state.alertas),
        const SizedBox(height: 24),
        RfFlotaAvisosSeccion(state: state),
      ],
    );
  }
}
