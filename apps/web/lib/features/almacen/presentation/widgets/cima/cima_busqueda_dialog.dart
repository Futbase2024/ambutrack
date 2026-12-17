import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/cima_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Busca medicamentos comercializados en CIMA (AEMPS) por nombre y devuelve la presentación elegida
Future<PresentacionCimaEntity?> mostrarCimaBusquedaDialog(BuildContext context, {String nombreInicial = ''}) {
  return showDialog<PresentacionCimaEntity>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<CimaCubit>(
      create: (BuildContext _) {
        final CimaCubit c = getIt<CimaCubit>();
        if (nombreInicial.trim().length >= 3) {
          c.buscarPorNombre(nombreInicial);
        }
        return c;
      },
      child: _CimaBusquedaDialog(nombreInicial: nombreInicial),
    ),
  );
}

class _CimaBusquedaDialog extends StatefulWidget {
  const _CimaBusquedaDialog({required this.nombreInicial});

  final String nombreInicial;

  @override
  State<_CimaBusquedaDialog> createState() => _CimaBusquedaDialogState();
}

class _CimaBusquedaDialogState extends State<_CimaBusquedaDialog> {
  late final TextEditingController _query = TextEditingController(text: widget.nombreInicial.trim());

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _buscar() {
    if (_query.text.trim().length >= 3) {
      context.read<CimaCubit>().buscarPorNombre(_query.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text(
                  'Buscar medicamento en CIMA',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Nomenclátor de la AEMPS. Elige la presentación exacta (dosis y envase) que tenéis en el almacén.',
                  style: TextStyle(fontSize: 13, color: AppColors.gray500),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _query,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _buscar(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Nombre o principio activo (mín. 3 letras)',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _buscar),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                const Flexible(child: _Resultados()),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Resultados extends StatelessWidget {
  const _Resultados();

  @override
  Widget build(BuildContext context) {
    final CimaState s = context.watch<CimaCubit>().state;
    final List<PresentacionCimaEntity>? r = s.resultados;
    if (s.cargando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: AppLoadingIndicator(message: 'Consultando CIMA...', size: 80)),
      );
    }
    if (s.error != null || r == null || r.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(
          s.error ?? (r == null ? 'Escribe un nombre y pulsa Intro.' : 'No hay medicamentos comercializados con ese nombre.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: s.error != null ? AppColors.error : AppColors.gray500),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: r.length,
        separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
        itemBuilder: (BuildContext context, int i) => CimaPresentacionTile(
          presentacion: r[i],
          onTap: () => Navigator.of(context).pop(r[i]),
        ),
      ),
    );
  }
}

/// Fila con una presentación de CIMA (nombre, principio activo, laboratorio y CN)
class CimaPresentacionTile extends StatelessWidget {
  const CimaPresentacionTile({required this.presentacion, required this.onTap, this.destacada = false, super.key});

  final PresentacionCimaEntity presentacion;
  final VoidCallback? onTap;

  /// Coincide con la dosis/envase del nombre del catálogo
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final PresentacionCimaEntity p = presentacion;
    final String? cn = p.codigoNacional;
    return ListTile(
      onTap: onTap,
      dense: true,
      tileColor: destacada ? AppColors.success.withValues(alpha: 0.06) : null,
      leading: destacada ? const Icon(Icons.check_circle_outline, color: AppColors.success, size: 20) : null,
      title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text(
        <String?>[p.principioActivo, p.laboratorio, if (p.receta) 'Con receta'].whereType<String>().join(' · '),
        style: const TextStyle(fontSize: 12, color: AppColors.gray500),
      ),
      trailing: Text(
        cn == null ? '—' : 'CN ${CodigoNacional.formatear(cn)}',
        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
      ),
    );
  }
}
