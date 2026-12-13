import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/states/states.dart';
import '../cubit/mi_cuadrante_state.dart';
import 'mi_turno_tarjeta.dart';

/// Lista de turnos agrupada por día, con "Hoy" resaltado
class MiCuadranteLista extends StatelessWidget {
  const MiCuadranteLista({super.key, required this.state, required this.onRefrescar});

  final MiCuadranteState state;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    final Map<DateTime, List<TurnoEntity>> dias = state.porDia;
    if (dias.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefrescar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const <Widget>[
            SizedBox(height: 80),
            AppEmptyState(
              icon: Icons.event_available_outlined,
              title: 'Sin turnos asignados',
              message: 'No tienes turnos en la última semana ni en las próximas cinco.',
            ),
          ],
        ),
      );
    }
    final List<DateTime> claves = dias.keys.toList();
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: claves.length,
        itemBuilder: (BuildContext context, int i) => _DiaSeccion(dia: claves[i], turnos: dias[claves[i]]!),
      ),
    );
  }
}

class _DiaSeccion extends StatelessWidget {
  const _DiaSeccion({required this.dia, required this.turnos});

  final DateTime dia;
  final List<TurnoEntity> turnos;

  @override
  Widget build(BuildContext context) {
    final DateTime ahora = DateTime.now();
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final bool esHoy = dia == hoy;
    final bool pasado = dia.isBefore(hoy);
    final String fecha = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(dia);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            esHoy ? 'Hoy · $fecha' : '${fecha[0].toUpperCase()}${fecha.substring(1)}',
            style: AppTextStyles.subtitle.copyWith(
              color: esHoy ? AppColors.primary : (pasado ? AppColors.onSurfaceMuted : AppColors.onSurface),
            ),
          ),
          const SizedBox(height: 8),
          for (final TurnoEntity t in turnos)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MiTurnoTarjeta(turno: t, atenuado: pasado),
            ),
        ],
      ),
    );
  }
}
