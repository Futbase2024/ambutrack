import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/repositories/control_farmacia_repository.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_state.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/revision_farmacia_inicio.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/revision_farmacia_tabla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Abre la revisión de farmacia (importar la hoja o recuento manual).
/// Devuelve el id de la revisión grabada, o null si se cancela.
Future<String?> mostrarRevisionFarmaciaDialog(BuildContext context, OrigenRevisionFarmacia origen) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<RevisionFarmaciaCubit>(
      create: (BuildContext _) => RevisionFarmaciaCubit(getIt<ControlFarmaciaRepository>())..iniciar(origen),
      child: const RevisionFarmaciaDialog(),
    ),
  );
}

/// Revisión de farmacia a pantalla casi completa
class RevisionFarmaciaDialog extends StatefulWidget {
  const RevisionFarmaciaDialog({super.key});

  @override
  State<RevisionFarmaciaDialog> createState() => _RevisionFarmaciaDialogState();
}

class _RevisionFarmaciaDialogState extends State<RevisionFarmaciaDialog> {
  final TextEditingController _observaciones = TextEditingController();

  @override
  void dispose() {
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _escuchar(BuildContext context, RevisionFarmaciaState state) async {
    final String? error = state.error;
    if (error != null) {
      await showResultDialog(context: context, title: 'No se pudo completar', message: error, type: ResultType.error);
      return;
    }
    final ResultadoRevisionFarmacia? r = state.resultado;
    if (state.operacion != OperacionRevisionFarmacia.guardada || r == null) {
      return;
    }
    await showResultDialog(
      context: context,
      title: 'Revisión guardada',
      message:
          '${r.lineas} productos revisados. ${r.ajustes} con el stock del almacén ajustado.'
          '${r.faltas > 0 ? '\n${r.faltas} productos a cero: tienes la hoja de pedido en la revisión.' : ''}',
      type: ResultType.success,
    );
    if (context.mounted) {
      Navigator.of(context).pop(r.revisionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RevisionFarmaciaCubit, RevisionFarmaciaState>(
      listenWhen: (RevisionFarmaciaState a, RevisionFarmaciaState b) =>
          (b.error != null && a.error != b.error) || a.operacion != b.operacion,
      listener: _escuchar,
      child: Dialog(
        insetPadding: const EdgeInsets.all(AppSizes.paddingLarge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1300, maxHeight: 900),
            child: Column(
              children: <Widget>[
                const _Cabecera(),
                const Divider(height: 1, color: AppColors.outline),
                const Expanded(child: _Cuerpo()),
                const Divider(height: 1, color: AppColors.outline),
                _Pie(observaciones: _observaciones),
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

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaState s = context.watch<RevisionFarmaciaCubit>().state;
    final String titulo = s.esImportacion ? 'Importar hoja de control de farmacia' : 'Revisión mensual de farmacia';
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, AppSizes.padding, AppSizes.padding, AppSizes.padding),
      child: Row(
        children: <Widget>[
          Icon(s.esImportacion ? Icons.document_scanner_outlined : Icons.fact_check_outlined, color: AppColors.primary),
          const SizedBox(width: AppSizes.spacingSmall),
          Text(
            titulo,
            style: const TextStyle(fontSize: AppSizes.fontLarge, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          if (s.archivoNombre != null) ...<Widget>[
            const SizedBox(width: AppSizes.spacingMedium),
            Flexible(
              child: Text(
                s.archivoNombre!,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.gray500),
              ),
            ),
          ],
          const Spacer(),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close),
            onPressed: s.ocupado ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RevisionFarmaciaCubit, RevisionFarmaciaState>(
      buildWhen: (RevisionFarmaciaState a, RevisionFarmaciaState b) =>
          a.operacion != b.operacion || a.lineas.isEmpty != b.lineas.isEmpty,
      builder: (BuildContext context, RevisionFarmaciaState s) {
        return switch (s.operacion) {
          OperacionRevisionFarmacia.cargando => const AppLoadingIndicator(message: 'Cargando catálogo y almacén...'),
          OperacionRevisionFarmacia.leyendo => const AppLoadingIndicator(
            message: 'Leyendo la hoja con IA... puede tardar uno o dos minutos.',
            icon: Icons.document_scanner_outlined,
          ),
          OperacionRevisionFarmacia.creandoProductos => const AppLoadingIndicator(
            message: 'Creando en el catálogo los productos que faltan...',
            icon: Icons.add_circle_outline,
          ),
          OperacionRevisionFarmacia.guardando => const AppLoadingIndicator(
            message: 'Guardando revisión...',
            icon: Icons.add_circle_outline,
          ),
          _ when s.esImportacion && s.lineas.isEmpty => const RevisionFarmaciaInicio(),
          _ => const RevisionFarmaciaTabla(),
        };
      },
    );
  }
}

class _Pie extends StatelessWidget {
  const _Pie({required this.observaciones});

  final TextEditingController observaciones;

  Future<void> _confirmar(BuildContext context) async {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final RevisionFarmaciaState s = cubit.state;
    final bool? ok = await showConfirmationDialog(
      context: context,
      title: 'Guardar revisión de farmacia',
      message:
          'El stock del almacén de cada producto marcado quedará igual a lo contado. '
          'Cada cambio queda registrado como ajuste en Movimientos de stock.',
      confirmText: 'Guardar',
      icon: Icons.fact_check_outlined,
      iconColor: AppColors.primary,
      confirmButtonColor: AppColors.primary,
      dobleConfirmacion: false,
      itemDetails: <String, String>{
        'Líneas que se graban': '${s.marcadasValidas}',
        'Sin producto o sin cantidad (no se graban)': '${s.marcadasIncompletas}',
        'Productos a cero': '${s.faltas}',
      },
      warningMessage: s.marcadasIncompletas > 0
          ? 'Hay líneas sin producto del catálogo o sin cantidad: no entran en el almacén. '
                'Cancela y usa "Crear los que faltan" para incluirlas.'
          : null,
    );
    if (ok == true) {
      await cubit.guardar(observaciones: observaciones.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaState s = context.watch<RevisionFarmaciaCubit>().state;
    final bool hayLineas = s.lineas.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingLarge, vertical: AppSizes.padding),
      child: Row(
        children: <Widget>[
          if (hayLineas) ...<Widget>[
            Text(
              '${s.marcadasValidas} listas · ${s.marcadasIncompletas} incompletas · ${s.faltas} a cero',
              style: const TextStyle(color: AppColors.gray700),
            ),
            const SizedBox(width: AppSizes.spacingLarge),
            Expanded(
              child: TextField(
                controller: observaciones,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Observaciones de la revisión (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ] else
            const Spacer(),
          const SizedBox(width: AppSizes.spacingMedium),
          if (s.sinProducto.isNotEmpty) ...<Widget>[
            const _BotonCrearFaltantes(),
            const SizedBox(width: AppSizes.spacingSmall),
          ],
          AppButton(
            label: 'Cancelar',
            variant: AppButtonVariant.outline,
            onPressed: s.ocupado ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          AppButton(
            label: 'Guardar revisión',
            icon: Icons.add,
            isLoading: s.operacion == OperacionRevisionFarmacia.guardando,
            onPressed: s.ocupado || s.marcadasValidas == 0 ? null : () => _confirmar(context),
          ),
        ],
      ),
    );
  }
}

/// Da de alta en el catálogo los medicamentos de la hoja que no existen (tras confirmar la lista)
class _BotonCrearFaltantes extends StatelessWidget {
  const _BotonCrearFaltantes();

  Future<void> _crear(BuildContext context) async {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final List<String> nombres = cubit.state.sinProducto;
    final bool? ok = await showConfirmationDialog(
      context: context,
      title: 'Crear productos que faltan',
      message:
          'Estos ${nombres.length} medicamentos de la hoja no están en el catálogo. Se darán de alta '
          '(Medicación, con control de caducidad) y quedarán asignados a sus filas para que, al guardar, '
          'entren también en el almacén.\n\n• ${nombres.join('\n• ')}',
      confirmText: 'Crear ${nombres.length}',
      icon: Icons.add_circle_outline,
      iconColor: AppColors.primary,
      confirmButtonColor: AppColors.primary,
      dobleConfirmacion: false,
      warningMessage:
          'Si alguno ya existe con otro nombre, cancela y asígnalo con "Elegir del catálogo" para no duplicarlo.',
    );
    if (ok == true) {
      await cubit.crearFaltantes();
    }
  }

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaState s = context.watch<RevisionFarmaciaCubit>().state;
    return AppButton(
      label: 'Crear los ${s.sinProducto.length} que faltan',
      icon: Icons.add_circle_outline,
      variant: AppButtonVariant.outline,
      isLoading: s.operacion == OperacionRevisionFarmacia.creandoProductos,
      onPressed: s.ocupado ? null : () => _crear(context),
    );
  }
}
