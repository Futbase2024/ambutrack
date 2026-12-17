import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_motivo_dialog.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../utils/rf_grupo_solicitud.dart';
import 'rf_hoja_stitch.dart';
import 'rf_preparar_linea.dart';

/// Hoja "Preparar": lote y unidades de cada producto del grupo. Al confirmar se reservan en el almacén
Future<void> mostrarPrepararSheet(BuildContext context, RfGrupoSolicitud grupo) {
  final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
  return mostrarHojaFarmacia<void>(
    context,
    builder: (_) => BlocProvider<RfSolicitudesCubit>.value(value: cubit, child: _PrepararSheet(grupo: grupo)),
  );
}

class _PrepararSheet extends StatefulWidget {
  const _PrepararSheet({required this.grupo});

  final RfGrupoSolicitud grupo;

  @override
  State<_PrepararSheet> createState() => _PrepararSheetState();
}

class _PrepararSheetState extends State<_PrepararSheet> {
  late final List<RfControlPreparacion> _controles = widget.grupo.lineas
      .where((SolicitudReposicionEntity s) => s.pendiente)
      .map(RfControlPreparacion.new)
      .toList();

  @override
  void initState() {
    super.initState();
    for (final RfControlPreparacion c in _controles) {
      _cargarLotes(c);
    }
  }

  Future<void> _cargarLotes(RfControlPreparacion c) async {
    final List<LoteAlmacenEntity> lotes = await context
        .read<RfSolicitudesCubit>()
        .lotesAlmacen(c.solicitud.productoId)
        .catchError((Object _) => <LoteAlmacenEntity>[]);
    if (mounted) {
      setState(() => c.asignarLotes(lotes));
    }
  }

  @override
  void dispose() {
    for (final RfControlPreparacion c in _controles) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _valido => _controles.isNotEmpty && _controles.every((RfControlPreparacion c) => c.valida);

  Future<void> _confirmar() async {
    final NavigatorState navigator = Navigator.of(context);
    final String? error = await context.read<RfSolicitudesCubit>().preparar(
      _controles.map((RfControlPreparacion c) => c.linea).toList(),
    );
    if (!mounted) {
      return;
    }
    navigator.pop();
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Reposición preparada' : 'No se ha podido preparar',
      message: error ??
          'Las unidades quedan reservadas en el almacén y se ha avisado a ${widget.grupo.solicitante}. '
              'Confirma la entrega cuando la recojan.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  /// Servida sin mover stock (p. ej. botella cambiada por el proveedor)
  Future<void> _sinAlmacen() async {
    final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
    final NavigatorState navigator = Navigator.of(context);
    final String? nota = await pedirMotivoJefatura(
      context,
      titulo: 'Atender sin almacén',
      mensaje: 'Se marcará como entregada sin mover stock del almacén. '
          'Indica cómo se ha atendido (p. ej. cambio de botella por el proveedor).',
      confirmar: 'Atender',
      color: AppColors.secondary,
      icono: Icons.task_alt,
    );
    if (nota == null || !mounted) {
      return;
    }
    final String? error = await cubit.atenderSinAlmacen(widget.grupo, nota);
    if (!mounted) {
      return;
    }
    navigator.pop();
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Solicitud atendida' : 'Error',
      message: error ?? 'Se ha avisado al solicitante.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool procesando = context.select((RfSolicitudesCubit c) => c.state.procesando);
    return RfHojaStitch(
      titulo: 'Preparar · ${widget.grupo.vehiculo}',
      subtitulo: widget.grupo.solicitante,
      ocupado: procesando,
      children: <Widget>[
        for (int i = 0; i < _controles.length; i++) ...<Widget>[
          if (i > 0) const Divider(height: 24, color: AppColors.outline),
          RfPrepararLinea(control: _controles[i], enabled: !procesando, onChanged: () => setState(() {})),
        ],
        const SizedBox(height: 8),
        RfBotonPrincipal(
          texto: 'Confirmar preparación',
          icono: Icons.inventory_rounded,
          color: AppColors.success,
          ocupado: procesando,
          onPressed: _valido ? _confirmar : null,
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: procesando ? null : _sinAlmacen,
          child: const Text('Atender sin almacén', style: TextStyle(color: AppColors.secondary)),
        ),
      ],
    );
  }
}
