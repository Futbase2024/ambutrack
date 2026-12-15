import 'dart:math' as math;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/widgets/common/traslado_gestion_helpers.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:material_ui/material_ui.dart';

part 'planificar_cronograma_partes.dart';

const double _kHora = 96;
const double _kEtiqueta = 210;
const double _kCarril = 28;

/// Cronograma del día: una fila por conductor y los traslados en su hora.
///
/// - Arrastrar un bloque a otro conductor lo reasigna; a "Sin asignar", lo desasigna
/// - Clic en un bloque: detalles del traslado
/// - Línea roja: hora actual (si es hoy)
class PlanificarCronograma extends StatelessWidget {
  const PlanificarCronograma({
    required this.traslados,
    required this.recursos,
    required this.analisis,
    required this.paciente,
    required this.ahora,
    required this.onAsignar,
    required this.onDesasignar,
    required this.onDetalle,
    super.key,
  });

  final List<TrasladoEntity> traslados;
  final List<RecursoTurno> recursos;
  final PlanificacionAnalisis analisis;
  final String Function(TrasladoEntity t) paciente;
  final DateTime ahora;
  final void Function(List<String> ids, RecursoTurno recurso) onAsignar;
  final ValueChanged<List<String>> onDesasignar;
  final ValueChanged<TrasladoEntity> onDetalle;

  List<TrasladoEntity> get _activos => traslados
      .where(
        (TrasladoEntity t) => t.horaProgramada != null && GrupoPlanificacion.of(t) != GrupoPlanificacion.cancelados,
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final List<TrasladoEntity> activos = _activos;
    final List<int> horas = activos.map((TrasladoEntity t) => t.horaProgramada!.toLocal().hour).toList();
    final int desde = math.min(6, horas.isEmpty ? 6 : horas.reduce(math.min));
    final int hasta = math.max(22, horas.isEmpty ? 22 : horas.reduce(math.max) + 2).clamp(0, 24);
    final _Escala escala = _Escala(desde: desde, hasta: hasta);

    // Conductores de turno + los que tienen traslados aunque no figuren en turnos
    final Map<String, String> nombres = <String, String>{
      for (final RecursoTurno r in recursos) r.idConductor: '${r.nombreConductor}\n${r.matricula}',
    };
    for (final TrasladoEntity t in activos) {
      if (t.idConductor != null) {
        nombres.putIfAbsent(
          t.idConductor!,
          () => '${t.conductorNombre ?? 'CONDUCTOR'}\n${t.matriculaVehiculo ?? ''}'.toUpperCase(),
        );
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Scrollbar(
        thumbVisibility: true,
        notificationPredicate: (ScrollNotification n) => n.metrics.axis == Axis.horizontal,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: _kEtiqueta + escala.ancho,
            child: Column(
              children: <Widget>[
                _Regla(escala: escala),
                Expanded(
                  child: ListView(
                    children: <Widget>[
                      _FilaCronograma(
                        titulo: 'SIN ASIGNAR',
                        subtitulo: 'Arrastra aquí para desasignar',
                        traslados: activos.where((TrasladoEntity t) => t.idConductor == null).toList(),
                        escala: escala,
                        crono: this,
                        destacada: true,
                        onSoltar: onDesasignar,
                      ),
                      for (final MapEntry<String, String> e in nombres.entries)
                        _FilaCronograma(
                          titulo: e.value.split('\n').first,
                          subtitulo: e.value.split('\n').last,
                          traslados: activos.where((TrasladoEntity t) => t.idConductor == e.key).toList(),
                          escala: escala,
                          crono: this,
                          recurso: analisis.recurso(e.key),
                          onSoltar: _soltarEn(e.key),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Soltar en un conductor: solo si está de turno (hace falta su vehículo)
  ValueChanged<List<String>>? _soltarEn(String idConductor) {
    final RecursoTurno? r = analisis.recurso(idConductor);
    return r == null ? null : (List<String> ids) => onAsignar(ids, r);
  }
}

/// Conversión hora ↔ píxeles
class _Escala {
  const _Escala({required this.desde, required this.hasta});

  final int desde;
  final int hasta;

  double get ancho => (hasta - desde) * _kHora;

  double x(DateTime d) => ((d.hour - desde) + d.minute / 60) * _kHora;
}

/// Fila de un conductor (o de "Sin asignar"): recibe bloques arrastrados
class _FilaCronograma extends StatelessWidget {
  const _FilaCronograma({
    required this.titulo,
    required this.subtitulo,
    required this.traslados,
    required this.escala,
    required this.crono,
    required this.onSoltar,
    this.recurso,
    this.destacada = false,
  });

  final String titulo;
  final String subtitulo;
  final List<TrasladoEntity> traslados;
  final _Escala escala;
  final PlanificarCronograma crono;
  final ValueChanged<List<String>>? onSoltar;
  final RecursoTurno? recurso;
  final bool destacada;

  /// Reparte los bloques en carriles para que no se tapen
  Map<String, int> _carriles() {
    final List<TrasladoEntity> orden = List<TrasladoEntity>.of(traslados)
      ..sort((TrasladoEntity a, TrasladoEntity b) => a.horaProgramada!.compareTo(b.horaProgramada!));
    final List<double> finCarril = <double>[];
    final Map<String, int> carril = <String, int>{};
    for (final TrasladoEntity t in orden) {
      final double x = escala.x(t.horaProgramada!.toLocal());
      int i = finCarril.indexWhere((double fin) => fin <= x);
      if (i < 0) {
        finCarril.add(0);
        i = finCarril.length - 1;
      }
      finCarril[i] = x + _kHora * 0.9;
      carril[t.id] = i;
    }
    return carril;
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, int> carril = _carriles();
    final int carriles = carril.isEmpty ? 1 : carril.values.reduce(math.max) + 1;
    final double alto = math.max(48, carriles * _kCarril + 10);
    final DateTime ahora = crono.ahora;
    return DragTarget<TrasladosArrastrados>(
      onWillAcceptWithDetails: (DragTargetDetails<TrasladosArrastrados> d) => onSoltar != null,
      onAcceptWithDetails: (DragTargetDetails<TrasladosArrastrados> d) => onSoltar?.call(d.data.ids),
      builder: (BuildContext context, List<TrasladosArrastrados?> ok, List<dynamic> _) => Container(
        height: alto,
        decoration: BoxDecoration(
          color: ok.isNotEmpty ? AppColors.primarySurface : (destacada ? AppColors.gray50 : Colors.white),
          border: const Border(bottom: BorderSide(color: AppColors.gray200)),
        ),
        child: Row(
          children: <Widget>[
            _EtiquetaFila(titulo: titulo, subtitulo: subtitulo, destacada: destacada),
            SizedBox(
              width: escala.ancho,
              child: Stack(
                children: <Widget>[
                  if (recurso?.inicio != null && recurso?.fin != null)
                    Positioned(
                      left: escala.x(recurso!.inicio!).clamp(0, escala.ancho),
                      width: (escala.x(recurso!.fin!) - escala.x(recurso!.inicio!)).clamp(0, escala.ancho),
                      top: 0,
                      bottom: 0,
                      child: ColoredBox(color: AppColors.success.withValues(alpha: 0.05)),
                    ),
                  if (ahora.hour >= escala.desde && ahora.hour < escala.hasta)
                    Positioned(
                      left: escala.x(ahora),
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2, color: AppColors.error),
                    ),
                  for (final TrasladoEntity t in traslados)
                    Positioned(
                      left: escala.x(t.horaProgramada!.toLocal()),
                      top: 5 + carril[t.id]! * _kCarril,
                      child: _BloqueTraslado(traslado: t, crono: crono),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
