import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_state.dart';
import 'mi_cuadrante_calendario.dart';
import 'mi_cuadrante_dia_fila.dart';
import 'mi_cuadrante_leyenda.dart';

/// Vista mensual: calendario + detalle del día seleccionado
class MiCuadranteVistaMes extends StatefulWidget {
  const MiCuadranteVistaMes({super.key, required this.state, required this.onRefrescar});

  final MiCuadranteState state;
  final Future<void> Function() onRefrescar;

  @override
  State<MiCuadranteVistaMes> createState() => _MiCuadranteVistaMesState();
}

class _MiCuadranteVistaMesState extends State<MiCuadranteVistaMes> {
  DateTime? _seleccionado;

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = soloDia(DateTime.now());
    final DateTime mes = DateTime(widget.state.ancla.year, widget.state.ancla.month);
    final RangoCuadrante rango = rangoDe(VistaCuadrante.mes, mes);
    final DateTime? elegido = _seleccionado;
    final DateTime seleccionado = elegido != null && rango.contiene(elegido)
        ? elegido
        : (rango.contiene(hoy) ? hoy : mes);
    return RefreshIndicator(
      onRefresh: widget.onRefrescar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: <Widget>[
          AppTarjeta(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
            child: MiCuadranteCalendario(
              mes: mes,
              porDia: widget.state.porDia,
              hoy: hoy,
              seleccionado: seleccionado,
              motivoDe: widget.state.motivoDe,
              esDiaDeGuardia: widget.state.esDiaDeGuardia,
              onSeleccionar: (DateTime d) => setState(() => _seleccionado = d),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 12, 4, 16),
            child: MiCuadranteLeyenda(),
          ),
          const Divider(color: AppColors.outline, height: 1),
          const SizedBox(height: 12),
          MiCuadranteDiaFila(
            dia: DiaCuadrante(
              fecha: seleccionado,
              turnos: widget.state.porDia[seleccionado] ?? const <TurnoEntity>[],
              motivoAusencia: widget.state.motivoDe(seleccionado),
            ),
            hoy: hoy,
            fichajes: widget.state.fichajes,
            guardia: widget.state.esDiaDeGuardia(seleccionado),
            festivo: widget.state.festivoDe(seleccionado),
          ),
        ],
      ),
    );
  }
}
