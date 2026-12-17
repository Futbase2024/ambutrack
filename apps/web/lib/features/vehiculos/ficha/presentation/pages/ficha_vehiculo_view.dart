import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/permissions/gestion_permisos.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_dialogs.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/cubit/ficha_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_header.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_resumen_tecnico.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_tab_bar.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_averias.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_consumo.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_documentacion.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_general.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_its.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_mantenimiento.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/tabs/ficha_tab_registros.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/vehiculos_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/vehiculos_state.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/widgets/vehiculo_form_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/export/vehiculo_qr_print.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ancho a partir del cual el resumen técnico va en columna a la derecha
const double _kAnchoDosColumnas = 1180;

/// Contenido de la ficha: cabecera, pestañas y resumen técnico
class FichaVehiculoView extends StatefulWidget {
  const FichaVehiculoView({super.key});

  @override
  State<FichaVehiculoView> createState() => _FichaVehiculoViewState();
}

class _FichaVehiculoViewState extends State<FichaVehiculoView> {
  FichaTab _tab = FichaTab.general;

  Future<void> _editar(VehiculoEntity v) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BlocProvider<VehiculosBloc>.value(
        value: context.read<VehiculosBloc>(),
        child: VehiculoFormDialog(vehiculo: v),
      ),
    );
  }

  /// Nueva orden de reparación con el vehículo y su kilometraje ya rellenos
  Future<void> _abrirParteTaller(VehiculoEntity v) {
    final DateTime ahora = DateTime.now();
    return showOrdenFormDialog(
      context,
      plantilla: OrdenReparacionEntity(
        id: '',
        empresaId: v.empresaId,
        vehiculoId: v.id,
        kilometrajeEntrada: v.kmActual?.round(),
        fechaEntrada: ahora,
        createdAt: ahora,
      ),
    );
  }

  void _abrirStock(VehiculoEntity v) {
    context.goNamed('flota_stock_vehiculo', pathParameters: <String, String>{'vehiculoId': v.id});
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VehiculosBloc, VehiculosState>(
      // Tras guardar desde el formulario se recarga la ficha
      listener: (BuildContext context, VehiculosState state) {
        if (state is VehiculosLoaded) {
          context.read<FichaVehiculoCubit>().cargar();
        }
      },
      child: BlocBuilder<FichaVehiculoCubit, FichaVehiculoState>(
        builder: (BuildContext context, FichaVehiculoState state) {
          final VehiculoEntity? v = state.vehiculo;
          if (v == null && state.cargando) {
            return const Center(child: CircularProgressIndicator());
          }
          if (v == null) {
            return FlotaLoadError(
              title: 'No se pudo cargar el vehículo',
              message: state.error ?? 'El vehículo no existe o no tienes acceso.',
              onRetry: () => context.read<FichaVehiculoCubit>().cargar(),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const _VolverFlota(),
                const SizedBox(height: 16),
                FichaHeader(
                  vehiculo: v,
                  onTaller: () => _abrirParteTaller(v),
                  onEditar: GestionPermisos.de(AppModule.vehiculos).si<VoidCallback>(
                    GestionCrud.editar,
                    () => _editar(v),
                  ),
                  onQr: () => imprimirQrVehiculo(v),
                ),
                const SizedBox(height: 24),
                FichaTabBar(
                  actual: _tab,
                  onChanged: (FichaTab t) => setState(() => _tab = t),
                  contadores: <FichaTab, int>{
                    FichaTab.averias: state.averias.where(averiaAbierta).length,
                    FichaTab.equipamiento: state.botellasOxigeno
                        .where((BotellaOxigenoEntity b) => !b.sinLectura && b.bajo)
                        .length,
                  },
                ),
                const SizedBox(height: 24),
                _Cuerpo(
                  contenido: _FichaTabContenido(
                    tab: _tab,
                    state: state,
                    vehiculo: v,
                    onAbrirStock: () => _abrirStock(v),
                  ),
                  resumen: FichaResumenTecnico(vehiculo: v),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Enlace de vuelta al listado de Flota
class _VolverFlota extends StatelessWidget {
  const _VolverFlota();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => context.go('/vehiculos'),
        icon: const Icon(Icons.arrow_back_rounded, size: 18),
        label: Text('Volver a Flota', style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500)),
        style: TextButton.styleFrom(foregroundColor: AppColors.onSurfaceMuted),
      ),
    );
  }
}

/// Contenido de pestaña + resumen técnico (a la derecha o debajo según el ancho)
class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.contenido, required this.resumen});

  final Widget contenido;
  final Widget resumen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth < _kAnchoDosColumnas) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[contenido, const SizedBox(height: 24), resumen],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: contenido),
            const SizedBox(width: 24),
            SizedBox(width: 360, child: resumen),
          ],
        );
      },
    );
  }
}

/// Selecciona el contenido de la pestaña activa
class _FichaTabContenido extends StatelessWidget {
  const _FichaTabContenido({
    required this.tab,
    required this.state,
    required this.vehiculo,
    required this.onAbrirStock,
  });

  final FichaTab tab;
  final FichaVehiculoState state;
  final VehiculoEntity vehiculo;
  final VoidCallback onAbrirStock;

  @override
  Widget build(BuildContext context) {
    switch (tab) {
      case FichaTab.general:
        return FichaTabGeneral(vehiculo: vehiculo);
      case FichaTab.documentacion:
        return FichaTabDocumentacion(vehiculoId: vehiculo.id, fichaTecnica: vehiculo.fichaTecnica);
      case FichaTab.its:
        return FichaTabIts(vehiculoId: vehiculo.id);
      case FichaTab.mantenimiento:
        return FichaTabMantenimiento(vehiculoId: vehiculo.id, mantenimientos: state.mantenimientos);
      case FichaTab.averias:
        return FichaTabAverias(averias: state.averias);
      case FichaTab.consumo:
        return FichaTabConsumo(vehiculo: vehiculo, consumos: state.consumos);
      case FichaTab.equipamiento:
        return FichaTabEquipamiento(
          vehiculoId: vehiculo.id,
          onAbrir: onAbrirStock,
          botellasOxigeno: state.botellasOxigeno,
        );
      case FichaTab.historial:
        return FichaTabHistorial(vehiculoId: vehiculo.id);
    }
  }
}
