import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/crear_producto_dialog.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/elegir_producto_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Columna "En la hoja / producto del catálogo" de una línea de revisión
class RevisionFarmaciaProducto extends StatelessWidget {
  const RevisionFarmaciaProducto({required this.linea, super.key});

  final LineaControlFarmacia linea;

  Future<void> _elegir(BuildContext context) async {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final String? id = await mostrarElegirProductoDialog(
      context,
      catalogo: cubit.state.catalogo,
      actual: linea.productoId,
      textoHoja: linea.nombreHoja,
    );
    if (id != null) {
      cubit.cambiarProducto(linea.indice, id);
    }
  }

  Future<void> _crear(BuildContext context) async {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final NuevoProductoFarmacia? nuevo = await mostrarCrearProductoDialog(context, nombreHoja: linea.nombreHoja);
    if (nuevo != null) {
      await cubit.crearProducto(linea.indice, nombre: nuevo.nombre, categoria: nuevo.categoria);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? producto = linea.productoNombre;
    final bool mismo = producto != null && producto.toUpperCase() == linea.nombreHoja.toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          linea.nombreHoja,
          style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.gray900),
        ),
        if (linea.productoId == null)
          Wrap(
            spacing: AppSizes.spacingMedium,
            children: <Widget>[
              _Enlace(
                icono: Icons.add_link,
                texto: 'Elegir del catálogo',
                color: AppColors.error,
                onTap: () => _elegir(context),
              ),
              _Enlace(
                icono: Icons.add_circle_outline,
                texto: 'Crear producto',
                color: AppColors.primary,
                onTap: () => _crear(context),
              ),
            ],
          )
        else
          _Enlace(
            icono: Icons.inventory_2_outlined,
            texto: mismo ? 'Catálogo' : producto ?? '',
            color: AppColors.gray600,
            onTap: () => _elegir(context),
          ),
      ],
    );
  }
}

class _Enlace extends StatelessWidget {
  const _Enlace({required this.icono, required this.texto, required this.color, required this.onTap});

  final IconData icono;
  final String texto;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                texto,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppSizes.fontSmall,
                  color: color,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.gray300,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
