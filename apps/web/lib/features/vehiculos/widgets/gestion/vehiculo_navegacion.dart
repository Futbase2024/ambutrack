import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Abre la ficha completa del vehículo (también con doble clic en la fila)
void abrirFichaVehiculo(BuildContext context, VehiculoEntity vehiculo) =>
    context.goNamed('flota_ficha_vehiculo', pathParameters: <String, String>{'vehiculoId': vehiculo.id});

/// Abre la pantalla de stock del vehículo (antigua acción "Ver" de la tabla)
void abrirStockVehiculo(BuildContext context, VehiculoEntity vehiculo) =>
    context.goNamed('flota_stock_vehiculo', pathParameters: <String, String>{'vehiculoId': vehiculo.id});
