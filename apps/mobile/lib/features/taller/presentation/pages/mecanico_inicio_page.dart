import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_cabecera_inicio.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../cubit/taller_ordenes_cubit.dart';
import '../utils/taller_formato.dart';
import '../widgets/taller_inicio_tarjeta.dart';
import '../widgets/taller_orden_card.dart';

/// Inicio del modo Mecánico: resumen de mis órdenes y las que tengo en curso
class MecanicoInicioPage extends StatelessWidget {
  const MecanicoInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TallerOrdenesCubit>(
      create: (_) => getIt<TallerOrdenesCubit>()..iniciar(usuarioId: usuarioTallerId(context), soloMias: true),
      child: const _MecanicoInicioView(),
    );
  }
}

class _MecanicoInicioView extends StatelessWidget {
  const _MecanicoInicioView();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          const JefaturaCabeceraInicio(etiqueta: 'Mecánico de Taller', acciones: <Widget>[SelectorModoChip()]),
          Expanded(
            child: BlocBuilder<TallerOrdenesCubit, TallerOrdenesState>(
              builder: (BuildContext context, TallerOrdenesState state) {
                final TallerOrdenesCubit cubit = context.read<TallerOrdenesCubit>();
                return JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Contenido(state: state),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final TallerOrdenesState state;

  /// Órdenes vivas asignadas a mí (abiertas, en proceso o esperando repuestos)
  List<OrdenReparacionEntity> get _enCurso => state.ordenes
      .where(
        (OrdenReparacionEntity o) =>
            o.mecanicoAsignado == state.usuarioId &&
            (SegmentoOrdenes.activas.estados.contains(o.estado) ||
                o.estado == EstadoOrdenReparacion.esperandoRepuestos),
      )
      .toList();

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>(rutaOrdenTaller(id));
    if (context.mounted) {
      await context.read<TallerOrdenesCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<OrdenReparacionEntity> enCurso = _enCurso;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        const TallerInicioTarjeta(soloMias: true, usarCubitDelPadre: true),
        const SizedBox(height: 16),
        JefaturaSeccion(
          titulo: 'Mis trabajos en curso',
          icono: Icons.engineering_rounded,
          contador: enCurso.length,
          child: enCurso.isEmpty
              ? const JefaturaVacio('No tienes órdenes asignadas en curso.')
              : Column(
                  children: <Widget>[
                    for (final OrdenReparacionEntity o in enCurso) ...<Widget>[
                      if (o != enCurso.first) const SizedBox(height: 12),
                      TallerOrdenCard(orden: o, onTap: () => _abrir(context, o.id)),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
