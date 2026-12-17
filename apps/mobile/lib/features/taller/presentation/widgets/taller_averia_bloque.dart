import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/taller_averia_cubit.dart';
import '../utils/taller_formato.dart';
import 'taller_campos.dart';
import 'taller_crear_orden_sheet.dart';
import 'taller_orden_card.dart';
import 'taller_selector_mecanico.dart';

/// Bloque "Taller" de la ficha de una avería: mecánico asignado, órdenes de reparación y "Crear orden".
///
/// [onAsignar] guarda el nuevo responsable de la avería (solo el jefe puede cambiarlo).
/// [onCambio] se llama al volver de una orden o al crearla (la BD puede haber cambiado la avería).
class TallerAveriaBloque extends StatelessWidget {
  const TallerAveriaBloque({
    super.key,
    required this.averia,
    required this.esJefe,
    required this.onAsignar,
    required this.onCambio,
  });

  final IncidenciaVehiculoEntity averia;
  final bool esJefe;
  final Future<bool> Function(MecanicoTallerEntity mecanico) onAsignar;
  final VoidCallback onCambio;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TallerAveriaCubit>(
      create: (_) => getIt<TallerAveriaCubit>()..cargar(averia),
      child: JefaturaBloqueTarjeta(
        titulo: 'Taller',
        child: _Contenido(averia: averia, esJefe: esJefe, onAsignar: onAsignar, onCambio: onCambio),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.averia, required this.esJefe, required this.onAsignar, required this.onCambio});

  final IncidenciaVehiculoEntity averia;
  final bool esJefe;
  final Future<bool> Function(MecanicoTallerEntity mecanico) onAsignar;
  final VoidCallback onCambio;

  bool get _cerrada => averia.estado == EstadoIncidencia.resuelta || averia.estado == EstadoIncidencia.cerrada;

  Future<void> _asignar(BuildContext context) async {
    final TallerAveriaCubit cubit = context.read<TallerAveriaCubit>();
    final MecanicoTallerEntity? elegido = await elegirMecanicoTaller(
      context,
      cargar: cubit.mecanicos,
      actualId: averia.asignadoA,
    );
    if (elegido != null) {
      await onAsignar(elegido);
    }
  }

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>(rutaOrdenTaller(id));
    if (context.mounted) {
      onCambio();
    }
  }

  Future<void> _crear(BuildContext context) async {
    final OrdenReparacionEntity? creada = await crearOrdenDesdeAveria(context, averia);
    if (creada != null && context.mounted) {
      await _abrir(context, creada.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TallerAveriaState state = context.watch<TallerAveriaCubit>().state;
    final String? asignado = averia.asignadoA;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _FilaMecanico(
          nombre: asignado == null ? 'Sin asignar' : (state.nombreDe(asignado) ?? 'Asignado'),
          accion: esJefe && !_cerrada ? (asignado == null ? 'Asignar' : 'Cambiar') : null,
          onAccion: () => _asignar(context),
        ),
        if (state.cargando)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
          ),
        for (final OrdenReparacionEntity o in state.ordenes) ...<Widget>[
          const SizedBox(height: 12),
          TallerOrdenCard(orden: o, onTap: () => _abrir(context, o.id)),
        ],
        if (!state.cargando && !_cerrada && !state.tieneOrdenViva) ...<Widget>[
          const SizedBox(height: 12),
          TallerBotonTintado(
            texto: 'Crear orden de reparación',
            icono: Icons.build_rounded,
            color: AppColors.primary,
            onPressed: () => _crear(context),
          ),
        ],
      ],
    );
  }
}

class _FilaMecanico extends StatelessWidget {
  const _FilaMecanico({required this.nombre, required this.accion, required this.onAccion});

  final String nombre;
  final String? accion;
  final VoidCallback onAccion;

  @override
  Widget build(BuildContext context) {
    final String? texto = accion;
    return Row(
      children: <Widget>[
        const Icon(Icons.engineering_rounded, size: 20, color: AppColors.onSurfaceMuted),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaFilaDato(etiqueta: 'Mecánico', valor: nombre.toUpperCase()),
        ),
        if (texto != null) TextButton(onPressed: onAccion, child: Text(texto)),
      ],
    );
  }
}
