import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/repositories/control_farmacia_repository.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/control_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/pagina/revision_farmacia_detalle.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/pagina/revisiones_farmacia_lista.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/revision_farmacia_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Control de caducidades de farmacia (`/almacen/control-farmacia`): revisión mensual del almacén sanitario
class ControlFarmaciaPage extends StatelessWidget {
  const ControlFarmaciaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<ControlFarmaciaCubit>(
        create: (BuildContext _) => ControlFarmaciaCubit(getIt<ControlFarmaciaRepository>())..cargar(),
        child: const Scaffold(
          backgroundColor: AppColors.surfacePage,
          body: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Cabecera(),
                SizedBox(height: 16),
                _Kpis(),
                Expanded(child: _Contenido()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  Future<void> _abrir(BuildContext context, OrigenRevisionFarmacia origen) async {
    final ControlFarmaciaCubit cubit = context.read<ControlFarmaciaCubit>();
    final String? id = await mostrarRevisionFarmaciaDialog(context, origen);
    if (id != null) {
      await cubit.cargar(abrir: id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Control de farmacia', style: AppTypography.pageTitle),
              const SizedBox(height: 4),
              Text(
                'Revisión mensual de caducidades y existencias del almacén sanitario. '
                'Cada revisión deja el stock igual a lo contado.',
                style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
        AppButton(
          label: 'Importar hoja (PDF)',
          icon: Icons.document_scanner_outlined,
          variant: AppButtonVariant.outline,
          onPressed: () => _abrir(context, OrigenRevisionFarmacia.importacion),
        ),
        const SizedBox(width: 8),
        AppButton(
          label: 'Nueva revisión',
          icon: Icons.add,
          onPressed: () => _abrir(context, OrigenRevisionFarmacia.manual),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh, color: AppColors.primary),
          onPressed: () => context.read<ControlFarmaciaCubit>().cargar(),
        ),
      ],
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis();

  @override
  Widget build(BuildContext context) {
    final ControlFarmaciaState s = context.watch<ControlFarmaciaCubit>().state;
    final RevisionFarmaciaEntity? r = s.seleccionada;
    if (r == null) {
      return const SizedBox.shrink();
    }
    final int urgentes = s.contarCaducidad(EstadoCaducidad.caducada) + s.contarCaducidad(EstadoCaducidad.esteMes);
    final int proximas = s.contarCaducidad(EstadoCaducidad.proxima);
    return FichaKpiRow(
      kpis: <FichaKpi>[
        FichaKpi(label: 'Revisión', value: DateFormat('dd/MM/yyyy').format(r.fecha)),
        FichaKpi(label: 'Productos', value: '${s.lineas.length}'),
        FichaKpi(label: 'A cero', value: '${s.faltas.length}', color: s.faltas.isEmpty ? null : AppColors.error),
        FichaKpi(label: 'Caducan este mes', value: '$urgentes', color: urgentes == 0 ? null : AppColors.warning),
        FichaKpi(label: 'Caducan ≤ 3 meses', value: '$proximas', color: proximas == 0 ? null : AppColors.info),
      ],
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido();

  @override
  Widget build(BuildContext context) {
    final ControlFarmaciaState s = context.watch<ControlFarmaciaCubit>().state;
    if (s.cargando && s.revisiones.isEmpty) {
      return const AppLoadingIndicator(message: 'Cargando revisiones...');
    }
    if (s.revisiones.isEmpty) {
      return Center(
        child: Text(
          s.error ??
              'Todavía no hay revisiones. Empieza importando la hoja en papel: así se crea la hoja de control '
                  'y se carga el stock del almacén.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceMuted),
        ),
      );
    }
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(width: 320, child: RevisionesFarmaciaLista()),
        SizedBox(width: 16),
        Expanded(child: RevisionFarmaciaDetalle()),
      ],
    );
  }
}
