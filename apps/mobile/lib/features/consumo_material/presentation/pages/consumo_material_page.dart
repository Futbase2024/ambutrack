import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../pedido_material/presentation/widgets/pedido_producto_fila.dart';
import '../cubit/consumo_material_cubit.dart';
import '../widgets/consumo_barra_inferior.dart';

/// "Material usado" en un traslado: unidades de la dotación del vehículo que se han gastado en el servicio
class ConsumoMaterialPage extends StatelessWidget {
  const ConsumoMaterialPage({super.key, required this.trasladoId, required this.vehiculoId, this.codigo});

  final String trasladoId;
  final String vehiculoId;
  final String? codigo;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ConsumoMaterialCubit>(
      create: (_) => ConsumoMaterialCubit(getIt(), trasladoId: trasladoId, vehiculoId: vehiculoId)..cargar(),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            AppCabecera(titulo: 'Material usado', subtitulo: codigo),
            const _Buscador(),
            const Expanded(child: SafeArea(top: false, bottom: false, child: _Lista())),
          ],
        ),
        bottomNavigationBar: const ConsumoBarraInferior(),
      ),
    );
  }
}

class _Buscador extends StatelessWidget {
  const _Buscador();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        onChanged: context.read<ConsumoMaterialCubit>().buscar,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: const Icon(Icons.search),
          hintText: 'Buscar material del vehículo',
          filled: true,
          fillColor: AppColors.surfaceCard,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConsumoMaterialCubit, ConsumoMaterialState>(
      builder: (BuildContext context, ConsumoMaterialState state) {
        if (state.cargando && state.dotacion.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final String? error = state.error;
        if (error != null) {
          return _Mensaje(texto: error, color: AppColors.error);
        }
        final List<StockVehiculoEntity> visibles = state.visibles;
        return ListView(
          children: <Widget>[
            if (state.previo.isNotEmpty) _Previo(previo: state.previo),
            if (visibles.isEmpty) const _Mensaje(texto: 'No hay material que coincida', color: AppColors.onSurfaceMuted),
            for (final StockVehiculoEntity s in visibles)
              PedidoProductoFila(
                nombre: (s.productoNombre ?? 'Material').toUpperCase(),
                detalle: 'En el vehículo: ${s.cantidadActual}',
                cantidad: state.cantidadDe(s.id),
                onCantidad: (int n) => context.read<ConsumoMaterialCubit>().fijarCantidad(s.id, n),
              ),
          ],
        );
      },
    );
  }
}

/// Lo que ya se registró en este traslado
class _Previo extends StatelessWidget {
  const _Previo({required this.previo});

  final List<ConsumoMaterialEntity> previo;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Ya registrado en este servicio',
            style: AppTextStyles.body.copyWith(color: AppColors.onPrimarySoft, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          for (final ConsumoMaterialEntity c in previo)
            Text(
              '• ${c.productoNombre} ×${c.cantidad}',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onPrimarySoft),
            ),
        ],
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(texto, textAlign: TextAlign.center, style: AppTextStyles.body.copyWith(color: color)),
    );
  }
}

/// Se abrió "Material usado" sin datos del traslado (enlace directo) o el traslado no tiene vehículo
class TrasladoSinVehiculoPage extends StatelessWidget {
  const TrasladoSinVehiculoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(titulo: 'Material usado'),
          Expanded(
            child: SafeArea(
              top: false,
              child: _Mensaje(
                texto: 'Abre "Material usado" desde el detalle de un traslado con vehículo asignado.',
                color: AppColors.onSurfaceMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
