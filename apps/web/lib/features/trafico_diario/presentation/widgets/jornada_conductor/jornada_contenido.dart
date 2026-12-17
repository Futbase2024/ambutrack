import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_avisos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_cabecera.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_kpis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_lateral.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_pie.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_timeline.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_traslados_lista.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:flutter/material.dart';

/// Maquetación de la jornada del conductor:
///
/// ```
/// ┌ cabecera ─────────────────────────────────────────┐
/// │ KPIs                                              │
/// │ línea de tiempo del turno                         │
/// ├ traslados del día ──────────┬ mapa / fichaje / alertas
/// └ pie: llamar · notificar · reasignar · cerrar ─────┘
/// ```
class JornadaContenido extends StatelessWidget {
  const JornadaContenido({
    required this.recurso,
    required this.ahora,
    required this.resumen,
    required this.analisis,
    required this.valores,
    required this.extras,
    required this.ruta,
    required this.rutaTotal,
    required this.onCerrar,
    required this.onDetalle,
    required this.onDesasignar,
    required this.onReasignar,
    required this.onRecalcularRuta,
    required this.onCopiarTelefono,
    required this.onNotificar,
    required this.onImprimir,
    required this.onAmpliarMapa,
    required this.onRutaCompartida,
    super.key,
  });

  final RecursoTurno recurso;
  final DateTime ahora;
  final JornadaConductorResumen resumen;
  final PlanificacionAnalisis analisis;
  final PlanificarTrasladoValores valores;

  /// null = cargando
  final JornadaExtras? extras;

  /// null = calculando
  final List<TrasladoConRutaInfo>? ruta;
  final int rutaTotal;
  final VoidCallback onCerrar;
  final ValueChanged<TrasladoEntity> onDetalle;
  final ValueChanged<TrasladoEntity> onDesasignar;
  final ValueChanged<List<TrasladoEntity>> onReasignar;
  final ValueChanged<List<TrasladoEntity>> onRecalcularRuta;
  final ValueChanged<String> onCopiarTelefono;
  final VoidCallback onNotificar;

  /// Recibe lo que se está mostrando para generar el informe
  final void Function(JornadaConductorResumen resumen, List<AvisoJornada> avisos) onImprimir;
  final VoidCallback onAmpliarMapa;

  /// Abre la propuesta de ruta compartida con los traslados del día
  final ValueChanged<List<TrasladoEntity>> onRutaCompartida;

  @override
  Widget build(BuildContext context) {
    final JornadaExtras? e = extras;
    final String? telefono = e?.contacto?.telefonoPreferente;
    final List<AvisoJornada> avisos = JornadaAvisos.calcular(
      resumen: resumen,
      analisis: analisis,
      ahora: ahora,
      extras: e,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        JornadaCabecera(recurso: recurso, ahora: ahora, contacto: e?.contacto, onCerrar: onCerrar),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: JornadaKpis(resumen: resumen),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const JornadaSeccionTitulo(texto: 'Línea de tiempo del turno', icono: Icons.timeline),
              JornadaTimeline(
                resumen: resumen,
                ahora: ahora,
                conflictos: analisis.conflictos.keys.toSet(),
                incidencias: e?.incidencias ?? const <IncidenciaTrasladoEntity>[],
                paciente: valores.paciente,
                onDetalle: onDetalle,
              ),
            ],
          ),
        ),
        const Divider(height: 20, color: AppColors.gray200),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      JornadaSeccionTitulo(
                        texto: 'Traslados del día (${resumen.traslados.length})',
                        icono: Icons.format_list_numbered,
                      ),
                      Expanded(
                        child: JornadaTrasladosLista(
                          resumen: resumen,
                          analisis: analisis,
                          valores: valores,
                          onDetalle: onDetalle,
                          onDesasignar: onDesasignar,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const VerticalDivider(width: 1, color: AppColors.gray200),
              Expanded(
                flex: 2,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 20, 16),
                  children: <Widget>[
                    JornadaMapa(
                      ruta: ruta,
                      totalTraslados: rutaTotal,
                      recorrido: e?.recorrido ?? const <UbicacionVehiculoEntity>[],
                      ultimaUbicacion: e?.ultimaUbicacion,
                      onRecalcular: () => onRecalcularRuta(resumen.traslados),
                      onAmpliar: onAmpliarMapa,
                    ),
                    const SizedBox(height: 18),
                    JornadaFichaje(recurso: recurso, extras: e),
                    const SizedBox(height: 18),
                    JornadaAlertas(avisos: avisos, cargando: e == null),
                  ],
                ),
              ),
            ],
          ),
        ),
        JornadaPie(
          telefono: telefono == null || telefono.isEmpty ? null : telefono,
          onCopiarTelefono: () => onCopiarTelefono(telefono ?? ''),
          onNotificar: e?.contacto?.usuarioId == null ? null : onNotificar,
          onImprimir: () => onImprimir(resumen, avisos),
          sinEmpezar: resumen.traslados.where(CalculoRutaCompartida.sinEmpezar).length,
          onRutaCompartida: () => onRutaCompartida(resumen.traslados),
          reasignables: resumen.reasignables.length,
          onReasignar: () => onReasignar(resumen.reasignables),
          onCerrar: onCerrar,
        ),
      ],
    );
  }
}
