import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'jp_elementos.dart';
import 'jp_formato.dart';

/// Jornada reconstruida a partir de fichajes sueltos de entrada y salida
class JpJornada {
  const JpJornada({this.entrada, this.salida});

  final RegistroFichajeEntity? entrada;
  final RegistroFichajeEntity? salida;

  bool get enCurso => entrada != null && salida == null;

  String? get matricula => entrada?.matricula ?? salida?.matricula;

  bool get manual => (entrada?.manual ?? false) || (salida?.manual ?? false);

  /// Empareja cada entrada con la siguiente salida. Devuelve las más recientes primero.
  static List<JpJornada> agrupar(List<RegistroFichajeEntity> fichajes) {
    final List<RegistroFichajeEntity> orden = <RegistroFichajeEntity>[...fichajes]
      ..sort((RegistroFichajeEntity a, RegistroFichajeEntity b) => a.fechaHora.compareTo(b.fechaHora));
    final List<JpJornada> jornadas = <JpJornada>[];
    RegistroFichajeEntity? abierta;
    for (final RegistroFichajeEntity r in orden) {
      if (r.tipo == 'entrada') {
        if (abierta != null) {
          jornadas.add(JpJornada(entrada: abierta));
        }
        abierta = r;
      } else {
        jornadas.add(JpJornada(entrada: abierta, salida: r));
        abierta = null;
      }
    }
    if (abierta != null) {
      jornadas.add(JpJornada(entrada: abierta));
    }
    return jornadas.reversed.toList();
  }
}

/// Fila "Hoy · 06:58 – En curso" / "8 dic · 07:02 – 15:04" con su duración
class JpJornadaFila extends StatelessWidget {
  const JpJornadaFila({super.key, required this.jornada});

  final JpJornada jornada;

  String get _titulo {
    final RegistroFichajeEntity? e = jornada.entrada;
    final RegistroFichajeEntity? s = jornada.salida;
    final DateTime ref = (e ?? s)!.fechaHora;
    final bool hoy = DateUtils.isSameDay(ref.toLocal(), DateTime.now());
    final String dia = hoy ? 'Hoy' : JpFormato.diaMes(ref);
    final String desde = e == null ? 'Sin entrada' : JpFormato.hora(e.fechaHora);
    final String hasta = s != null ? JpFormato.hora(s.fechaHora) : (hoy && e != null ? 'En curso' : 'Sin salida');
    return '$dia · $desde – $hasta';
  }

  @override
  Widget build(BuildContext context) {
    final JpJornada j = jornada;
    final RegistroFichajeEntity? e = j.entrada;
    final RegistroFichajeEntity? s = j.salida;
    final bool hoy = e != null && DateUtils.isSameDay(e.fechaHora.toLocal(), DateTime.now());
    final String? m = j.matricula;
    return JpFila(
      titulo: _titulo,
      subtitulo: <String>[if (m != null) 'Unidad $m', if (j.manual) 'Manual'].join(' · '),
      fin: e != null && s != null
          ? Text(
              JpFormato.duracion(s.fechaHora.difference(e.fechaHora)),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.onSurfaceMuted,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            )
          : (j.enCurso && hoy
                ? Text(
                    'Activo',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.success, fontWeight: FontWeight.w600),
                  )
                : JpChip.tono('Incompleto', AppColors.error)),
    );
  }
}
