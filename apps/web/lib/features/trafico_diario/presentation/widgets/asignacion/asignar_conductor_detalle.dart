import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:material_ui/material_ui.dart';

/// Panel inferior con el detalle del candidato seleccionado: motivos de la
/// evaluación y servicios que ya tiene ese día
class AsignarConductorDetalle extends StatelessWidget {
  const AsignarConductorDetalle({required this.candidato, required this.valores, super.key});

  final CandidatoEvaluado? candidato;
  final PlanificarTrasladoValores valores;

  @override
  Widget build(BuildContext context) {
    final CandidatoEvaluado? c = candidato;
    return Container(
      height: 132,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.tableBorder),
        borderRadius: BorderRadius.circular(6),
      ),
      child: c == null
          ? const Center(
              child: Text(
                'Selecciona un conductor para ver el detalle',
                style: TextStyle(fontSize: 12.5, color: AppColors.gray500),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: _Motivos(candidato: c)),
                const VerticalDivider(width: 1, color: AppColors.tableBorder),
                Expanded(child: _ServiciosDia(candidato: c, valores: valores)),
              ],
            ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.children});

  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: AppColors.tableHeaderBg,
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: AppColors.tableHeaderText,
            ),
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(10, 6, 10, 6), children: children),
        ),
      ],
    );
  }
}

class _Motivos extends StatelessWidget {
  const _Motivos({required this.candidato});

  final CandidatoEvaluado candidato;

  @override
  Widget build(BuildContext context) {
    final CandidatoEvaluado c = candidato;
    final List<Widget> lineas = <Widget>[
      if (c.bloqueo != null) _Linea(icono: Icons.block, color: AppColors.error, texto: c.bloqueo!),
      for (final String a in c.avisos) _Linea(icono: Icons.warning_amber_rounded, color: AppColors.warning, texto: a),
      for (final String f in c.aFavor) _Linea(icono: Icons.check, color: AppColors.success, texto: f),
    ];
    return _Seccion(
      titulo: 'EVALUACIÓN · ${c.recurso.nombreConductor.toUpperCase()}',
      children: lineas.isEmpty
          ? const <Widget>[_Linea(icono: Icons.check, color: AppColors.primary, texto: 'Sin incidencias')]
          : lineas,
    );
  }
}

class _ServiciosDia extends StatelessWidget {
  const _ServiciosDia({required this.candidato, required this.valores});

  final CandidatoEvaluado candidato;
  final PlanificarTrasladoValores valores;

  String _texto(TrasladoEntity t) {
    final String o = valores.localidadOrigen(t);
    final String d = valores.localidadDestino(t);
    final String ruta = '${o.isEmpty ? valores.origen(t) : o} → ${d.isEmpty ? valores.destino(t) : d}';
    return '${EvaluadorCandidatos.hhmm(t.horaProgramada?.toLocal())}  ${valores.tipo(t)}  $ruta';
  }

  @override
  Widget build(BuildContext context) {
    final List<TrasladoEntity> lista = candidato.asignados;
    return _Seccion(
      titulo: 'SERVICIOS DEL DÍA (${lista.length})',
      children: lista.isEmpty
          ? const <Widget>[_Linea(icono: Icons.event_available, color: AppColors.gray500, texto: 'Sin servicios')]
          : <Widget>[
              for (final TrasladoEntity t in lista)
                _Linea(
                  icono: Icons.schedule,
                  color: AppColors.gray500,
                  texto: _texto(t),
                  colorTexto: AppColors.gray800,
                ),
            ],
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.icono, required this.color, required this.texto, this.colorTexto});

  final IconData icono;
  final Color color;
  final String texto;
  final Color? colorTexto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: colorTexto ?? color),
            ),
          ),
        ],
      ),
    );
  }
}
