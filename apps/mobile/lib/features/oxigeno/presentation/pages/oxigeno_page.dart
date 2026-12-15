import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../pedido_material/presentation/widgets/pedido_resultado.dart';
import '../../../vehiculo/presentation/widgets/vehiculo_asignado_gate.dart';
import '../cubit/oxigeno_cubit.dart';
import '../widgets/botella_oxigeno_tarjeta.dart';

/// Nivel de las botellas de oxígeno de la ambulancia; las bajas se piden solas a farmacia
class OxigenoPage extends StatelessWidget {
  const OxigenoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Oxígeno'),
        backgroundColor: AppColors.surfaceCard,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: VehiculoAsignadoGate(
          envoltorio: (Widget cuerpo) => cuerpo,
          builder: (BuildContext context, String vehiculoId) => BlocProvider<OxigenoCubit>(
            create: (_) => OxigenoCubit(getIt(), vehiculoId: vehiculoId)..cargar(),
            child: const _OxigenoView(),
          ),
        ),
      ),
    );
  }
}

class _OxigenoView extends StatelessWidget {
  const _OxigenoView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OxigenoCubit, OxigenoState>(
      builder: (BuildContext context, OxigenoState state) {
        final OxigenoCubit cubit = context.read<OxigenoCubit>();
        final String? error = state.error;
        if (state.cargando && state.botellas.isEmpty) {
          return const AppListSkeleton();
        }
        if (error != null) {
          return AppErrorState(title: 'Error', message: error, onRetry: cubit.cargar);
        }
        if (state.botellas.isEmpty) {
          return const AppEmptyState(
            icon: Icons.propane_tank_outlined,
            title: 'Sin botellas',
            message: 'Este vehículo no tiene botellas de oxígeno en su dotación.',
          );
        }
        return Column(
          children: <Widget>[
            Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.cargar,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.botellas.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (BuildContext context, int i) {
                    if (i == 0) {
                      return _Ayuda(umbral: state.botellas.first.umbralBajoPct);
                    }
                    final BotellaOxigenoEntity b = state.botellas[i - 1];
                    return BotellaOxigenoTarjeta(
                      botella: b,
                      nivel: state.nivelDe(b),
                      editado: state.niveles.containsKey(b.clave),
                      habilitado: !state.guardando,
                      onNivel: (double v) => cubit.fijarNivel(b, v),
                    );
                  },
                ),
              ),
            ),
            _BotonGuardar(cambios: state.niveles.length, guardando: state.guardando),
          ],
        );
      },
    );
  }
}

class _Ayuda extends StatelessWidget {
  const _Ayuda({required this.umbral});

  /// Umbral bajo (%) configurado por la empresa
  final int umbral;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mira el manómetro de cada botella y marca su nivel. Al guardar, las que estén al '
              '$umbral % o menos se piden automáticamente a farmacia.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onPrimarySoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonGuardar extends StatelessWidget {
  const _BotonGuardar({required this.cambios, required this.guardando});

  final int cambios;
  final bool guardando;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: cambios == 0 || guardando ? null : () => _guardar(context),
          icon: guardando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.save),
          label: Text(cambios == 0 ? 'Mueve el nivel de alguna botella' : 'Guardar $cambios lectura(s)'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
    );
  }

  Future<void> _guardar(BuildContext context) async {
    final GuardadoOxigeno g = await context.read<OxigenoCubit>().guardar();
    if (!context.mounted) {
      return;
    }
    final ResultadoLecturasOxigeno? r = g.resultado;
    if (r == null) {
      await showProfessionalResultDialog(
        context,
        title: 'No se han guardado',
        message: g.error ?? 'Inténtalo de nuevo.',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
      return;
    }
    final bool pedidas = r.creadas.isNotEmpty;
    final String detalle = textoResultadoReposicion(
      creadas: r.creadas,
      omitidas: r.omitidas,
      intro: 'Oxígeno bajo: se ha pedido reposición a farmacia de',
    );
    await showProfessionalResultDialog(
      context,
      title: pedidas ? 'Reposición pedida' : 'Niveles guardados',
      message: detalle.isEmpty ? 'Se han guardado ${r.lecturas} lectura(s).' : detalle,
      icon: pedidas ? Icons.warning_amber_rounded : Icons.check_circle_outline,
      iconColor: pedidas ? AppColors.warning : AppColors.success,
    );
  }
}
