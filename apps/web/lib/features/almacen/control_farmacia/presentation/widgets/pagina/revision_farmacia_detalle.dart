import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/control_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/control_farmacia_comunes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/control_farmacia_pdf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Detalle de la revisión elegida: líneas por sección, filtros y PDF (hoja de control y pedido)
class RevisionFarmaciaDetalle extends StatelessWidget {
  const RevisionFarmaciaDetalle({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Barra(),
          Divider(height: 1, color: AppColors.outline),
          _Cabecera(),
          Expanded(child: _Lineas()),
        ],
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra();

  @override
  Widget build(BuildContext context) {
    final ControlFarmaciaState s = context.watch<ControlFarmaciaCubit>().state;
    final RevisionFarmaciaEntity? r = s.seleccionada;
    final bool listo = r != null && !s.cargandoLineas && s.lineas.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: AppSizes.spacingSmall,
              children: <Widget>[
                for (final FiltroDetalleFarmacia f in FiltroDetalleFarmacia.values)
                  ChoiceChip(
                    label: Text(f.etiqueta),
                    selected: s.filtro == f,
                    onSelected: (_) => context.read<ControlFarmaciaCubit>().cambiarFiltro(f),
                  ),
              ],
            ),
          ),
          AppButton(
            label: 'Hoja de control',
            icon: Icons.picture_as_pdf_outlined,
            variant: AppButtonVariant.outline,
            onPressed: listo ? () => ControlFarmaciaPdf.imprimirControl(r, s.lineas) : null,
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          AppButton(
            label: 'Hoja de pedido',
            icon: Icons.shopping_cart_outlined,
            onPressed: listo ? () => ControlFarmaciaPdf.imprimirPedido(r, s.lineas) : null,
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding, vertical: 8),
      child: const Row(
        children: <Widget>[
          Expanded(child: Text('MEDICAMENTO', style: estilo)),
          SizedBox(width: 260, child: Text('CADUCIDADES', style: estilo)),
          SizedBox(
            width: 90,
            child: Text('ANTES', style: estilo, textAlign: TextAlign.center),
          ),
          SizedBox(
            width: 90,
            child: Text('CONTADO', style: estilo, textAlign: TextAlign.center),
          ),
          SizedBox(width: 100, child: Text('STOCK', style: estilo)),
        ],
      ),
    );
  }
}

class _Lineas extends StatelessWidget {
  const _Lineas();

  @override
  Widget build(BuildContext context) {
    final ControlFarmaciaState s = context.watch<ControlFarmaciaCubit>().state;
    if (s.cargandoLineas) {
      return const AppLoadingIndicator(message: 'Cargando revisión...');
    }
    final List<RevisionFarmaciaLineaEntity> visibles = s.visibles;
    if (visibles.isEmpty) {
      return const Center(
        child: Text('Ninguna línea con este filtro.', style: TextStyle(color: AppColors.gray500)),
      );
    }
    final Map<String, int> porSeccion = <String, int>{};
    for (final RevisionFarmaciaLineaEntity l in visibles) {
      porSeccion[l.seccion] = (porSeccion[l.seccion] ?? 0) + 1;
    }
    final DateTime? hoy = s.seleccionada?.fecha;
    return ListView.builder(
      itemCount: visibles.length,
      itemBuilder: (BuildContext context, int i) {
        final RevisionFarmaciaLineaEntity l = visibles[i];
        final Widget fila = _Linea(linea: l, hoy: hoy);
        if (i > 0 && visibles[i - 1].seccion == l.seccion) {
          return fila;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SeccionFarmaciaCabecera(seccion: l.seccion, total: porSeccion[l.seccion]!),
            fila,
          ],
        );
      },
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.linea, this.hoy});

  final RevisionFarmaciaLineaEntity linea;
  final DateTime? hoy;

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaLineaEntity l = linea;
    final bool otroNombre = l.nombreHoja != null && l.nombreHoja!.toUpperCase() != l.productoNombre.toUpperCase();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.gray100)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.nombreVisible,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.gray900),
                ),
                if (otroNombre)
                  Text(
                    l.productoNombre,
                    style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray500),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 260,
            child: CaducidadesChips(fechas: l.caducidades, conUnidades: l.cantidadContada > 0, hoy: hoy),
          ),
          SizedBox(
            width: 90,
            child: Text(
              '${l.cantidadAnterior}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.gray500),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              '${l.cantidadContada}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: l.cantidadContada == 0 ? AppColors.error : AppColors.gray900,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: l.ajustada
                ? const FarmaciaEtiqueta(texto: 'Ajustado', color: AppColors.warning, icono: Icons.tune)
                : const FarmaciaEtiqueta(texto: 'Sin cambios', color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}
