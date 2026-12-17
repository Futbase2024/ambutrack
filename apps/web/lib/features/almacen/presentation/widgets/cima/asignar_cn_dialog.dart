import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/asignar_cn_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/cima_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/cima/asignar_cn_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asigna el Código Nacional a los medicamentos del catálogo que no lo tienen,
/// eligiendo la presentación de CIMA producto a producto.
///
/// Devuelve cuántos CN se han asignado (para refrescar la lista si hace falta).
Future<int?> mostrarAsignarCnDialog(BuildContext context, List<ProductoEntity> productos) {
  return showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<AsignarCnCubit>(create: (BuildContext _) => getIt<AsignarCnCubit>()..iniciar(productos)),
        BlocProvider<CimaCubit>(create: (BuildContext _) => getIt<CimaCubit>()),
      ],
      child: const _AsignarCnDialog(),
    ),
  );
}

class _AsignarCnDialog extends StatelessWidget {
  const _AsignarCnDialog();

  void _onError(BuildContext context, AsignarCnState s) {
    showResultDialog(
      context: context,
      title: 'No se pudo asignar',
      message: s.error!,
      type: ResultType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AsignarCnCubit, AsignarCnState>(
      listenWhen: (AsignarCnState a, AsignarCnState b) => b.error != null && a.error != b.error,
      listener: _onError,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 760),
            child: const Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Cabecera(),
                  SizedBox(height: 16),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SizedBox(width: 340, child: _ListaPendientes()),
                        SizedBox(width: 20),
                        Expanded(child: AsignarCnPanel()),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  _PieAcciones(),
                ],
              ),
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
    final AsignarCnState s = context.watch<AsignarCnCubit>().state;
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.qr_code_2, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Asignar Código Nacional desde CIMA',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              Text(
                'Elige para cada medicamento la presentación exacta (dosis y envase) que tenéis en el almacén.',
                style: TextStyle(fontSize: 13, color: AppColors.gray500),
              ),
            ],
          ),
        ),
        _Contador(texto: '${s.pendientes.length} pendientes', color: AppColors.warning),
        const SizedBox(width: 8),
        _Contador(texto: '${s.asignados} asignados', color: AppColors.success),
      ],
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class _ListaPendientes extends StatelessWidget {
  const _ListaPendientes();

  @override
  Widget build(BuildContext context) {
    final AsignarCnState s = context.watch<AsignarCnCubit>().state;
    if (s.pendientes.isEmpty) {
      return const Center(
        child: Text(
          'Todos los medicamentos activos tienen Código Nacional.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.gray500),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: ListView.separated(
        itemCount: s.pendientes.length,
        separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
        itemBuilder: (BuildContext context, int i) {
          final ProductoEntity p = s.pendientes[i];
          final bool sel = p.id == s.seleccionadoId;
          return ListTile(
            dense: true,
            selected: sel,
            selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
            title: Text(
              p.nombre,
              style: TextStyle(fontSize: 13, fontWeight: sel ? FontWeight.w700 : FontWeight.w500),
            ),
            subtitle: p.codigo == null ? null : Text(p.codigo!, style: const TextStyle(fontSize: 11)),
            onTap: () => context.read<AsignarCnCubit>().seleccionar(p.id),
          );
        },
      ),
    );
  }
}

class _PieAcciones extends StatelessWidget {
  const _PieAcciones();

  @override
  Widget build(BuildContext context) {
    final AsignarCnState s = context.watch<AsignarCnCubit>().state;
    return Row(
      children: <Widget>[
        const Expanded(
          child: Text(
            'Los productos que no sean medicamentos (apósitos, alcohol, lubricantes...) pueden quedarse sin CN.',
            style: TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
        ),
        OutlinedButton.icon(
          onPressed: s.pendientes.length > 1 && !s.guardando ? context.read<AsignarCnCubit>().omitir : null,
          icon: const Icon(Icons.skip_next, size: 18),
          label: const Text('Omitir'),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: s.guardando ? null : () => Navigator.of(context).pop(s.asignados),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
