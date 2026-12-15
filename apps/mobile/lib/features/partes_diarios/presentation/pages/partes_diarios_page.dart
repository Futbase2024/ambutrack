import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../registro_horario/domain/repositories/turno_actual_repository.dart';
import '../../../servicios/domain/repositories/traslados_repository.dart';
import '../cubit/partes_lista_cubit.dart';
import '../widgets/lista/parte_hoy_card.dart';
import '../widgets/lista/partes_anteriores_lista.dart';
import '../widgets/lista/partes_cabecera.dart';
import '../widgets/parte_diario_widgets.dart';

/// Partes diarios (rediseño Stitch): parte de hoy + partes anteriores.
///
/// Cada parte es un inicio de turno (km, combustible, cierre). Tocar un parte
/// abre el detalle del día con fichajes, servicios y PDF.
class PartesDiariosPage extends StatelessWidget {
  const PartesDiariosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.read<AuthBloc>().state;
    final TPersonalEntity? personal = auth is AuthAuthenticated ? auth.personal : null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          const PartesCabecera(titulo: 'Partes diarios'),
          Expanded(
            child: SafeArea(
              top: false,
              child: personal == null
                  ? const ParteMensaje(
                      icon: Icons.person_off_outlined,
                      texto: 'Tu usuario no está vinculado a una ficha de personal.',
                    )
                  : BlocProvider<PartesListaCubit>(
                      create: (_) => PartesListaCubit(
                        turnoRepository: getIt<TurnoActualRepository>(),
                        trasladosRepository: getIt<TrasladosRepository>(),
                        personalId: personal.id,
                      )..cargar(),
                      child: const _PartesListaView(),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartesListaView extends StatelessWidget {
  const _PartesListaView();

  @override
  Widget build(BuildContext context) {
    final PartesListaCubit cubit = context.read<PartesListaCubit>();
    return BlocBuilder<PartesListaCubit, PartesListaState>(
      builder: (BuildContext context, PartesListaState state) => switch (state) {
        PartesListaLoading() => const Center(child: CircularProgressIndicator()),
        PartesListaError(:final String message) => ParteMensaje(
            icon: Icons.error_outline,
            texto: message,
            onReintentar: cubit.cargar,
          ),
        PartesListaLoaded() => RefreshIndicator(
            onRefresh: cubit.cargar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: <Widget>[
                ParteHoyCard(parte: state.hoy, hoy: DateUtils.dateOnly(DateTime.now())),
                const SizedBox(height: 24),
                PartesAnterioresLista(partes: state.anteriores),
              ],
            ),
          ),
      },
    );
  }
}
