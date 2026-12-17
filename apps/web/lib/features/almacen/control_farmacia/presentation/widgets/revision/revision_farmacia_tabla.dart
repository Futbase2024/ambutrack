import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/preparador_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_state.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/control_farmacia_comunes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/elegir_producto_dialog.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/revision/revision_farmacia_fila.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Revisión línea a línea: filtros, avisos de la lectura y tabla editable por secciones
class RevisionFarmaciaTabla extends StatelessWidget {
  const RevisionFarmaciaTabla({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Barra(),
        _Avisos(),
        _Cabecera(),
        Expanded(child: _Lista()),
      ],
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra();

  Future<void> _anadir(BuildContext context) async {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final List<String> secciones = cubit.state.lineas.map((LineaControlFarmacia l) => l.seccion).toSet().toList();
    final String? r = await mostrarElegirProductoDialog(
      context,
      catalogo: cubit.state.catalogo,
      secciones: secciones,
      pedirSeccion: true,
    );
    final List<String>? partes = r?.split('|');
    if (partes != null && partes.length == 2) {
      cubit.anadirProducto(partes[0], partes[1]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaState s = context.watch<RevisionFarmaciaCubit>().state;
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, AppSizes.padding, AppSizes.paddingLarge, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: AppSizes.spacingSmall,
              runSpacing: AppSizes.spacingSmall,
              children: <Widget>[
                for (final FiltroRevisionFarmacia f in FiltroRevisionFarmacia.values)
                  ChoiceChip(
                    label: Text(f == FiltroRevisionFarmacia.revisar ? '${f.etiqueta} (${s.porRevisar})' : f.etiqueta),
                    selected: s.filtro == f,
                    onSelected: (_) => cubit.cambiarFiltro(f),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 240,
            child: TextField(
              onChanged: cubit.buscar,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 18),
                hintText: 'Buscar medicamento',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          AppButton(
            label: 'Añadir producto',
            icon: Icons.add,
            variant: AppButtonVariant.outline,
            onPressed: () => _anadir(context),
          ),
        ],
      ),
    );
  }
}

class _Avisos extends StatelessWidget {
  const _Avisos();

  @override
  Widget build(BuildContext context) {
    final List<String> avisos = context.select((RevisionFarmaciaCubit c) => c.state.avisosLectura);
    if (avisos.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, 0, AppSizes.paddingLarge, 8),
      padding: const EdgeInsets.all(AppSizes.paddingSmall),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Text(
        'Avisos de la lectura:\n${avisos.join('\n')}',
        style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray800),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    const TextStyle estilo = TextStyle(
      fontSize: AppSizes.fontXs,
      fontWeight: FontWeight.w700,
      color: AppColors.gray600,
    );
    return Container(
      color: AppColors.gray50,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingSmall, vertical: 8),
      child: const Row(
        children: <Widget>[
          SizedBox(width: RevisionFarmaciaColumnas.marca),
          SizedBox(
            width: RevisionFarmaciaColumnas.estado,
            child: Text('ESTADO', style: estilo),
          ),
          Expanded(child: Text('EN LA HOJA / PRODUCTO DEL CATÁLOGO', style: estilo)),
          SizedBox(
            width: RevisionFarmaciaColumnas.caducidades,
            child: Text('CADUCIDADES (M/AA)', style: estilo),
          ),
          SizedBox(
            width: RevisionFarmaciaColumnas.ahora,
            child: Text('AHORA', style: estilo, textAlign: TextAlign.center),
          ),
          SizedBox(
            width: RevisionFarmaciaColumnas.contado,
            child: Text('CONTADO', style: estilo, textAlign: TextAlign.center),
          ),
          SizedBox(width: RevisionFarmaciaColumnas.accion),
        ],
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaState s = context.watch<RevisionFarmaciaCubit>().state;
    final List<LineaControlFarmacia> visibles = s.visibles;
    if (visibles.isEmpty) {
      return Center(
        child: Text(
          s.lineas.isEmpty
              ? 'La hoja de control está vacía: importa primero la hoja en papel o añade productos.'
              : 'Ninguna línea con este filtro.',
          style: const TextStyle(color: AppColors.gray500),
        ),
      );
    }
    final Set<String> repetidos = PreparadorControlFarmacia.repetidos(s.lineas);
    final Map<String, int> porSeccion = <String, int>{};
    for (final LineaControlFarmacia l in visibles) {
      porSeccion[l.seccion] = (porSeccion[l.seccion] ?? 0) + 1;
    }
    return ListView.builder(
      itemCount: visibles.length,
      itemBuilder: (BuildContext context, int i) {
        final LineaControlFarmacia l = visibles[i];
        final bool nuevaSeccion = i == 0 || visibles[i - 1].seccion != l.seccion;
        final Widget fila = RevisionFarmaciaFila(
          key: ValueKey<int>(l.indice),
          linea: l,
          repetido: l.productoId != null && repetidos.contains(l.productoId),
        );
        return nuevaSeccion
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SeccionFarmaciaCabecera(seccion: l.seccion, total: porSeccion[l.seccion]!),
                  fila,
                ],
              )
            : fila;
      },
    );
  }
}
