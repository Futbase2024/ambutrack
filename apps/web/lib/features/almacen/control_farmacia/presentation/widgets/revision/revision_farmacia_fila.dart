import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/control_farmacia_comunes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/revision_farmacia_producto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Anchos de las columnas de la tabla de revisión (cabecera y filas)
class RevisionFarmaciaColumnas {
  const RevisionFarmaciaColumnas._();

  static const double marca = 44;
  static const double estado = 130;
  static const double caducidades = 220;
  static const double ahora = 70;
  static const double contado = 90;
  static const double accion = 44;
}

/// Una línea de la revisión: producto, caducidades y unidades contadas (editables)
class RevisionFarmaciaFila extends StatelessWidget {
  const RevisionFarmaciaFila({required this.linea, required this.repetido, super.key});

  final LineaControlFarmacia linea;

  /// El producto está en otra línea marcada (se sumarán al grabar)
  final bool repetido;

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final LineaControlFarmacia l = linea;
    return Opacity(
      opacity: l.incluir ? 1 : 0.5,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingSmall, vertical: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.gray100)),
        ),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: RevisionFarmaciaColumnas.marca,
              child: Checkbox(value: l.incluir, onChanged: (_) => cubit.alternar(l.indice)),
            ),
            SizedBox(
              width: RevisionFarmaciaColumnas.estado,
              child: _EstadoLinea(linea: l, repetido: repetido),
            ),
            Expanded(child: RevisionFarmaciaProducto(linea: l)),
            SizedBox(
              width: RevisionFarmaciaColumnas.caducidades,
              child: _CampoCaducidades(linea: l, key: ValueKey<String>('cad-${l.indice}')),
            ),
            SizedBox(
              width: RevisionFarmaciaColumnas.ahora,
              child: Text(
                l.cantidadActual?.toString() ?? '—',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.gray600),
              ),
            ),
            SizedBox(
              width: RevisionFarmaciaColumnas.contado,
              child: _CampoCantidad(linea: l, key: ValueKey<String>('cant-${l.indice}')),
            ),
            SizedBox(
              width: RevisionFarmaciaColumnas.accion,
              child: l.dudosa && l.valida
                  ? IconButton(
                      tooltip: 'Dar por revisada',
                      icon: const Icon(Icons.task_alt, color: AppColors.success, size: 20),
                      onPressed: () => cubit.marcarRevisada(l.indice),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _EstadoLinea extends StatelessWidget {
  const _EstadoLinea({required this.linea, required this.repetido});

  final LineaControlFarmacia linea;
  final bool repetido;

  @override
  Widget build(BuildContext context) {
    final (String texto, Color color, IconData icono) = switch (linea.estado) {
      EstadoLineaControl.sinProducto => ('Sin producto', AppColors.error, Icons.link_off),
      EstadoLineaControl.sinCantidad => ('Sin cantidad', AppColors.error, Icons.help_outline),
      EstadoLineaControl.dudosa => ('Revisar', AppColors.warning, Icons.visibility_outlined),
      EstadoLineaControl.correcta when linea.esFalta => ('A cero', AppColors.error, Icons.remove_shopping_cart),
      EstadoLineaControl.correcta => ('Correcta', AppColors.success, Icons.check),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        FarmaciaEtiqueta(texto: texto, color: color, icono: icono),
        if (repetido) ...<Widget>[
          const SizedBox(height: 4),
          const FarmaciaEtiqueta(
            texto: 'Se suma',
            color: AppColors.info,
            icono: Icons.merge_type,
            tooltip: 'Este producto está en varias filas: al grabar se suman las unidades y se juntan las fechas',
          ),
        ],
      ],
    );
  }
}

class _CampoCaducidades extends StatefulWidget {
  const _CampoCaducidades({required this.linea, super.key});

  final LineaControlFarmacia linea;

  @override
  State<_CampoCaducidades> createState() => _CampoCaducidadesState();
}

class _CampoCaducidadesState extends State<_CampoCaducidades> {
  late final TextEditingController _ctrl = TextEditingController(
    text: CaducidadFarmacia.formatoLista(widget.linea.caducidades),
  );
  bool _invalida = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _cambiar(String texto) {
    final List<DateTime>? fechas = CaducidadFarmacia.leerLista(texto);
    setState(() => _invalida = fechas == null);
    if (fechas != null) {
      context.read<RevisionFarmaciaCubit>().cambiarCaducidades(widget.linea.indice, fechas);
    }
  }

  @override
  Widget build(BuildContext context) {
    final EstadoCaducidad? peor = (widget.linea.cantidad ?? 0) > 0
        ? CaducidadFarmacia.peor(widget.linea.caducidades)
        : null;
    final Color color = _invalida ? AppColors.error : (peor?.color ?? AppColors.gray300);
    return Padding(
      padding: const EdgeInsets.only(right: AppSizes.spacingSmall),
      child: TextField(
        controller: _ctrl,
        onChanged: _cambiar,
        textInputAction: TextInputAction.next,
        style: const TextStyle(fontSize: AppSizes.fontSmall),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'M/AA, M/AA',
          helperText: _invalida ? 'Formato: 4/27, 12/28' : peor?.etiqueta,
          helperStyle: TextStyle(fontSize: AppSizes.fontXs, color: color),
          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: color)),
          focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: color, width: 1.5)),
        ),
      ),
    );
  }
}

class _CampoCantidad extends StatefulWidget {
  const _CampoCantidad({required this.linea, super.key});

  final LineaControlFarmacia linea;

  @override
  State<_CampoCantidad> createState() => _CampoCantidadState();
}

class _CampoCantidadState extends State<_CampoCantidad> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.linea.cantidad?.toString() ?? '');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LineaControlFarmacia l = widget.linea;
    final Color color = l.cantidad == null ? AppColors.error : (l.cambia ? AppColors.warning : AppColors.gray300);
    return TextField(
      controller: _ctrl,
      textAlign: TextAlign.center,
      textInputAction: TextInputAction.next,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(5),
      ],
      onChanged: (String v) => context.read<RevisionFarmaciaCubit>().cambiarCantidad(l.indice, int.tryParse(v)),
      style: TextStyle(fontWeight: FontWeight.w700, color: l.esFalta ? AppColors.error : AppColors.gray900),
      decoration: InputDecoration(
        isDense: true,
        hintText: '—',
        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: color)),
        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: color, width: 1.5)),
      ),
    );
  }
}
