import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import '../bloc/caducidades_state.dart';
import '../widgets/detalle/detalle_acciones.dart';
import '../widgets/detalle/detalle_caducidad_card.dart';
import '../widgets/detalle/detalle_info_cards.dart';
import '../widgets/detalle/detalle_producto_header.dart';

/// Página de detalle de un item con caducidad
///
/// Muestra información completa del item:
/// - Producto (nombre + nombre comercial + categoría)
/// - Fecha de caducidad + días restantes
/// - Lote, ubicación, cantidad
/// - Estado de caducidad con badge
/// - Botones de acción (Solicitar Reposición, Registrar Incidencia)
class DetalleCaducidadPage extends StatelessWidget {
  const DetalleCaducidadPage({
    super.key,
    required this.item,
    required this.vehiculoId,
  });

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: Text(
          'Detalle de Caducidad',
          style: AppTextStyles.titleSmall.copyWith(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: BlocConsumer<CaducidadesBloc, CaducidadesState>(
        listener: (context, state) {
          state.maybeWhen(
            accionExitosa: (mensaje, vehiculoIdEstado) {
              // Recargar datos después de una acción exitosa
              context.read<CaducidadesBloc>().add(
                    CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId),
                  );
            },
            orElse: () {},
          );
        },
        builder: (context, state) {
          // Buscar el item actualizado en la lista; mientras carga, usar el original
          final StockVehiculoEntity itemActual = state.maybeWhen(
            loaded: (items, alertas, vehiculoIdEstado, filtro, total, ok, proximos, criticos, caducados, refresh) =>
                items.firstWhere((StockVehiculoEntity i) => i.id == item.id, orElse: () => item),
            orElse: () => item,
          );

          return SafeArea(
            child: _DetalleCaducidadContenido(item: itemActual, vehiculoId: vehiculoId),
          );
        },
      ),
    );
  }
}

/// Contenido desplazable del detalle
class _DetalleCaducidadContenido extends StatelessWidget {
  const _DetalleCaducidadContenido({required this.item, required this.vehiculoId});

  final StockVehiculoEntity item;
  final String vehiculoId;

  /// Las acciones secundarias solo aplican a items críticos o caducados
  bool get _mostrarAccionesSecundarias =>
      item.estadoCaducidad == 'critico' || item.estadoCaducidad == 'caducado';

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DetalleProductoHeader(item: item),
          const SizedBox(height: 20),
          DetalleInformacionPrincipalCard(item: item),
          const SizedBox(height: AppSizes.spacingMedium),
          DetalleCaducidadCard(item: item),
          const SizedBox(height: AppSizes.spacingMedium),
          DetalleUbicacionLoteCard(item: item),
          const SizedBox(height: AppSizes.spacingLarge),
          DetalleAccionesPrincipales(item: item, vehiculoId: vehiculoId),
          const SizedBox(height: AppSizes.spacingMedium),
          if (_mostrarAccionesSecundarias) ...[
            DetalleAccionesSecundarias(item: item, vehiculoId: vehiculoId),
            const SizedBox(height: AppSizes.spacingMedium),
          ],
        ],
      ),
    );
  }
}
