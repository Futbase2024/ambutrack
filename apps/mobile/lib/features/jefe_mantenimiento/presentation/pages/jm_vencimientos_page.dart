import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jm_vencimientos_cubit.dart';
import '../widgets/jm_vencimiento_sheet.dart';
import '../widgets/jm_vencimientos_lista.dart';

/// Todos los vencimientos con plazo de la flota, agrupados por urgencia.
///
/// Si llega [abrirId], abre el detalle de ese vencimiento al cargar (desde el Inicio).
class JmVencimientosPage extends StatelessWidget {
  const JmVencimientosPage({super.key, this.abrirId});

  final String? abrirId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmVencimientosCubit>(
      create: (_) => getIt<JmVencimientosCubit>()..cargar(),
      child: _JmVencimientosView(abrirId: abrirId),
    );
  }
}

class _JmVencimientosView extends StatefulWidget {
  const _JmVencimientosView({required this.abrirId});

  final String? abrirId;

  @override
  State<_JmVencimientosView> createState() => _JmVencimientosViewState();
}

class _JmVencimientosViewState extends State<_JmVencimientosView> {
  bool _abierto = false;

  void _abrirInicial(JmVencimientosState state) {
    final String? id = widget.abrirId;
    if (_abierto || id == null || state.carga != CargaJefatura.listo) {
      return;
    }
    _abierto = true;
    final AlertaMantenimientoEntity? alerta = state.alertas
        .where((AlertaMantenimientoEntity a) => a.id == id)
        .firstOrNull;
    if (alerta != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          mostrarVencimientoSheet(context, alerta);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: BlocConsumer<JmVencimientosCubit, JmVencimientosState>(
        listener: (_, JmVencimientosState state) => _abrirInicial(state),
        builder: (BuildContext context, JmVencimientosState state) {
          final JmVencimientosCubit cubit = context.read<JmVencimientosCubit>();
          return Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Vencimientos',
                subtitulo: state.carga == CargaJefatura.listo ? '${state.alertas.length} pendientes de la flota' : null,
                inferior: state.alertas.isEmpty ? null : JmFiltroTipos(state: state, onElegir: cubit.filtrar),
              ),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Contenido(state: state),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final JmVencimientosState state;

  @override
  Widget build(BuildContext context) {
    final List<AlertaMantenimientoEntity> visibles = state.visibles;
    if (state.alertas.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          SizedBox(height: 48),
          AppEmptyState(
            icon: Icons.event_available_outlined,
            title: 'Sin vencimientos pendientes',
            message: 'ITV, seguros, homologaciones y revisiones de la flota están al día.',
          ),
        ],
      );
    }
    return SafeArea(
      top: false,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          JmVencimientosResumen(state: state),
          for (final TramoVencimiento t in TramoVencimiento.values)
            if (visibles.any((AlertaMantenimientoEntity a) => TramoVencimiento.de(a) == t)) ...<Widget>[
              const SizedBox(height: 16),
              JmTramoVencimientos(
                tramo: t,
                alertas: visibles.where((AlertaMantenimientoEntity a) => TramoVencimiento.de(a) == t).toList(),
                onAbrir: (AlertaMantenimientoEntity a) => mostrarVencimientoSheet(context, a),
              ),
            ],
        ],
      ),
    );
  }
}
