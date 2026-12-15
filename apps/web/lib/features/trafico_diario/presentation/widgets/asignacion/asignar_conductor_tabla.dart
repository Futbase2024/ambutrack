import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_dot_label.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_ocupacion.dart';
import 'package:material_ui/material_ui.dart';

/// Estado del candidato (texto y color) para la columna ESTADO
(String, Color) estadoCandidato(CandidatoEvaluado c) {
  if (c.esActual) {
    return ('Asignado', AppColors.info);
  }
  return switch (c.nivel) {
    NivelCandidato.recomendado => ('Recomendado', AppColors.success),
    NivelCandidato.disponible => ('Disponible', AppColors.primary),
    NivelCandidato.conAvisos => ('Con avisos', AppColors.warning),
    NivelCandidato.noApto => ('No apto', AppColors.error),
  };
}

/// Motivo principal a mostrar en la columna OBSERVACIONES
String observacionCandidato(CandidatoEvaluado c) =>
    c.bloqueo ?? c.avisos.firstOrNull ?? c.aFavor.firstOrNull ?? '';

/// Anchos de columna (null = flexible)
const List<(String, double?, int)> _columnas = <(String, double?, int)>[
  ('', 34, 0),
  ('CONDUCTOR', null, 3),
  ('VEHÍCULO', 92, 0),
  ('TURNO', 98, 0),
  ('SERV.', 52, 0),
  ('OCUPACIÓN DEL TURNO', 150, 0),
  ('ESTADO', 118, 0),
  ('OBSERVACIONES', null, 4),
];

/// Celda con el ancho de su columna
class _Celda extends StatelessWidget {
  const _Celda({required this.columna, required this.child});

  final int columna;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (String _, double? ancho, int flex) = _columnas[columna];
    final Widget c = Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: child);
    return ancho != null ? SizedBox(width: ancho, child: c) : Expanded(flex: flex, child: c);
  }
}

/// Rejilla de candidatos: cabecera fija y filas compactas
class AsignarConductorTabla extends StatelessWidget {
  const AsignarConductorTabla({
    required this.candidatos,
    required this.seleccionado,
    required this.onTap,
    required this.keys,
    required this.objetivos,
    required this.evaluador,
    required this.vacio,
    super.key,
  });

  final List<CandidatoEvaluado> candidatos;
  final String? seleccionado;
  final ValueChanged<CandidatoEvaluado> onTap;
  final Map<String, GlobalKey> keys;
  final List<TrasladoEntity> objetivos;
  final EvaluadorCandidatos evaluador;

  /// Texto si no hay filas
  final String vacio;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.tableBorder),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Column(
          children: <Widget>[
            const _Cabecera(),
            Expanded(
              child: candidatos.isEmpty
                  ? Center(child: Text(vacio, style: const TextStyle(fontSize: 13, color: AppColors.gray500)))
                  : SingleChildScrollView(
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < candidatos.length; i++)
                            _Fila(
                              key: keys.putIfAbsent(candidatos[i].idConductor, GlobalKey.new),
                              candidato: candidatos[i],
                              par: i.isOdd,
                              seleccionado: candidatos[i].idConductor == seleccionado,
                              objetivos: objetivos,
                              evaluador: evaluador,
                              onTap: () => onTap(candidatos[i]),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      decoration: const BoxDecoration(
        color: AppColors.tableHeaderBg,
        border: Border(bottom: BorderSide(color: AppColors.tableBorder)),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < _columnas.length; i++)
            _Celda(
              columna: i,
              child: Text(
                _columnas[i].$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: AppColors.tableHeaderText,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.candidato,
    required this.par,
    required this.seleccionado,
    required this.objetivos,
    required this.evaluador,
    required this.onTap,
    super.key,
  });

  final CandidatoEvaluado candidato;
  final bool par;
  final bool seleccionado;
  final List<TrasladoEntity> objetivos;
  final EvaluadorCandidatos evaluador;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final CandidatoEvaluado c = candidato;
    final (String estado, Color color) = estadoCandidato(c);
    final Color fondo = seleccionado ? AppColors.primarySurface : (par ? AppColors.gray50 : Colors.white);
    const TextStyle texto = TextStyle(fontSize: 12.5, color: AppColors.gray900);
    return Material(
      color: fondo,
      child: InkWell(
        onTap: c.seleccionable ? onTap : null,
        hoverColor: AppColors.gray100,
        mouseCursor: c.seleccionable ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: seleccionado ? AppColors.primary : Colors.transparent, width: 3),
              bottom: const BorderSide(color: AppColors.gray200, width: 0.5),
            ),
          ),
          child: Opacity(
            opacity: c.seleccionable ? 1 : 0.55,
            child: Row(
              children: <Widget>[
                _Celda(
                  columna: 0,
                  child: Icon(
                    seleccionado ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    size: 16,
                    color: seleccionado ? AppColors.primary : AppColors.gray400,
                  ),
                ),
                _Celda(columna: 1, child: _Texto(c.recurso.nombreConductor.toUpperCase(), texto, negrita: true)),
                _Celda(columna: 2, child: _Texto(c.recurso.matricula, texto)),
                _Celda(columna: 3, child: _Texto(_turno(c), texto)),
                _Celda(columna: 4, child: _Texto('${c.asignados.length}', texto)),
                _Celda(
                  columna: 5,
                  child: OcupacionTurnoBar(
                    recurso: c.recurso,
                    asignados: c.asignados,
                    objetivos: objetivos,
                    evaluador: evaluador,
                    conAvisos: c.avisos.isNotEmpty,
                  ),
                ),
                _Celda(columna: 6, child: GestionDotLabel(label: estado, color: color, fontSize: 12)),
                _Celda(
                  columna: 7,
                  child: _Texto(
                    observacionCandidato(c),
                    texto.copyWith(color: c.seleccionable ? color : AppColors.error),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _turno(CandidatoEvaluado c) => c.recurso.inicio == null || c.recurso.fin == null
      ? '—'
      : '${EvaluadorCandidatos.hhmm(c.recurso.inicio)} – ${EvaluadorCandidatos.hhmm(c.recurso.fin)}';
}

class _Texto extends StatelessWidget {
  const _Texto(this.texto, this.estilo, {this.negrita = false});

  final String texto;
  final TextStyle estilo;
  final bool negrita;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: negrita ? estilo.copyWith(fontWeight: FontWeight.w600) : estilo,
    );
  }
}
