import 'package:material_ui/material_ui.dart';

import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_state.dart';
import 'mi_cuadrante_dia_fila.dart';
import 'mi_cuadrante_resumen.dart';

/// Vista semanal: los 7 días (con turno o libres) y, si es la semana actual,
/// el turno en curso o próximo arriba
class MiCuadranteVistaSemana extends StatelessWidget {
  const MiCuadranteVistaSemana({super.key, required this.state, required this.onRefrescar});

  final MiCuadranteState state;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    final DateTime ahora = DateTime.now();
    final DateTime hoy = soloDia(ahora);
    final RangoCuadrante rango = rangoDe(VistaCuadrante.semana, state.ancla);
    final bool esActual = rango.contiene(hoy);
    final List<DiaCuadrante> dias = construirSemanas(
      state.porDia,
      desde: rango.desde,
      hasta: DateTime(rango.hasta.year, rango.hasta.month, rango.hasta.day - 1),
      motivoDe: state.motivoDe,
    ).expand((SemanaCuadrante s) => s.dias).toList();
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          if (esActual)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: MiCuadranteResumen(turno: state.proximo, ahora: ahora, esDiaDeGuardia: state.esDiaDeGuardia),
            ),
          for (final DiaCuadrante d in dias)
            MiCuadranteDiaFila(
              dia: d,
              hoy: hoy,
              fichajes: state.fichajes,
              guardia: state.esDiaDeGuardia(d.fecha),
              festivo: state.festivoDe(d.fecha),
            ),
        ],
      ),
    );
  }
}
