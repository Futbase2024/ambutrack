import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/cima_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/cima/cima_busqueda_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Campo de Código Nacional con consulta a CIMA (AEMPS): por CN o buscando por nombre.
///
/// Al encontrar el medicamento llama a [onPresentacion] para que el formulario rellene sus datos.
class ProductoCnCimaField extends StatelessWidget {
  const ProductoCnCimaField({
    required this.controller,
    required this.nombreProducto,
    required this.onPresentacion,
    super.key,
  });

  final TextEditingController controller;

  /// Nombre escrito en el formulario (búsqueda inicial por nombre)
  final String nombreProducto;
  final ValueChanged<PresentacionCimaEntity> onPresentacion;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CimaCubit>(
      create: (BuildContext _) => getIt<CimaCubit>(),
      child: _CnCimaCuerpo(controller: controller, nombreProducto: nombreProducto, onPresentacion: onPresentacion),
    );
  }
}

class _CnCimaCuerpo extends StatelessWidget {
  const _CnCimaCuerpo({required this.controller, required this.nombreProducto, required this.onPresentacion});

  final TextEditingController controller;
  final String nombreProducto;
  final ValueChanged<PresentacionCimaEntity> onPresentacion;

  Future<void> _buscarPorNombre(BuildContext context) async {
    final PresentacionCimaEntity? p = await mostrarCimaBusquedaDialog(context, nombreInicial: nombreProducto);
    if (p != null) {
      onPresentacion(p);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CimaCubit, CimaState>(
      listenWhen: (CimaState a, CimaState b) => a.resultados != b.resultados && (b.resultados?.isNotEmpty ?? false),
      listener: (BuildContext _, CimaState s) => onPresentacion(s.resultados!.first),
      builder: (BuildContext context, CimaState s) {
        final CimaCubit cubit = context.read<CimaCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: GestionTextField(
                    controller: controller,
                    hint: 'CN de la caja, ej.: 652437.4',
                    validator: CodigoNacional.validar,
                    onChanged: (_) => cubit.limpiar(),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Rellenar nombre comercial, principio activo y receta desde CIMA (AEMPS)',
                  child: OutlinedButton.icon(
                    onPressed: s.cargando ? null : () => _consultar(cubit),
                    icon: const Icon(Icons.travel_explore, size: 18),
                    label: const Text('Consultar CIMA'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(child: _EstadoConsulta(estado: s)),
                TextButton.icon(
                  onPressed: s.cargando ? null : () => _buscarPorNombre(context),
                  icon: const Icon(Icons.search, size: 16),
                  label: const Text('¿No tienes el CN? Buscar por nombre'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _consultar(CimaCubit cubit) {
    final String? error = CodigoNacional.validar(controller.text);
    if (CodigoNacional.normalizar(controller.text) == null || error != null) {
      return;
    }
    cubit.buscarPorCn(controller.text);
  }
}

/// Línea bajo el campo: consultando, encontrado, no encontrado o error
class _EstadoConsulta extends StatelessWidget {
  const _EstadoConsulta({required this.estado});

  final CimaState estado;

  @override
  Widget build(BuildContext context) {
    final List<PresentacionCimaEntity>? r = estado.resultados;
    final (IconData icono, Color color, String texto) = switch (estado) {
      CimaState(cargando: true) => (Icons.hourglass_top, AppColors.gray500, 'Consultando CIMA...'),
      CimaState(error: final String e) => (Icons.error_outline, AppColors.error, e),
      _ when r == null => (Icons.info_outline, AppColors.gray500, 'Escribe el CN y pulsa Consultar CIMA'),
      _ when r.isEmpty => (Icons.help_outline, AppColors.warning, 'Ese CN no aparece en CIMA'),
      _ => (Icons.check_circle_outline, AppColors.success, 'CIMA: ${r.first.nombre}'),
    };
    return Row(
      children: <Widget>[
        Icon(icono, size: 15, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}
