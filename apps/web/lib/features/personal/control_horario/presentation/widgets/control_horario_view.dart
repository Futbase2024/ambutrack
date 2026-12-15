import 'dart:async';

import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_bloc.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_event.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_state.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_barras.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_contenido.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_correcciones.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_paneles.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/export/control_horario_export.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Control horario: Hoy, Jornadas, Resumen mensual e Incidencias
class ControlHorarioView extends StatefulWidget {
  const ControlHorarioView({this.tabInicial = ControlHorarioTab.hoy, super.key});

  final ControlHorarioTab tabInicial;

  @override
  State<ControlHorarioView> createState() => _ControlHorarioViewState();
}

class _ControlHorarioViewState extends State<ControlHorarioView> with ControlHorarioCorrecciones<ControlHorarioView> {
  final TextEditingController _search = TextEditingController();
  late ControlHorarioTab _tab = widget.tabInicial;
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month);
  ControlHorarioFiltrosEstado _f = const ControlHorarioFiltrosEstado();
  String? _jornadaId;
  String? _personaId;
  Timer? _timerHoy;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _timerHoy?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _cargar() {
    _timerHoy?.cancel();
    final DateTime hoy = DateTime.now();
    if (_tab == ControlHorarioTab.hoy) {
      final DateTime d = DateTime(hoy.year, hoy.month, hoy.day);
      context.read<ControlHorarioBloc>().add(ControlHorarioCargaSolicitada(desde: d, hasta: d));
      // En directo: se recalcula cada 2 minutos
      _timerHoy = Timer.periodic(
        const Duration(minutes: 2),
        (_) => context.read<ControlHorarioBloc>().add(const ControlHorarioRefrescado()),
      );
      return;
    }
    final DateTime fin = DateTime(_mes.year, _mes.month + 1, 0);
    context.read<ControlHorarioBloc>().add(ControlHorarioCargaSolicitada(desde: _mes, hasta: fin));
  }

  void _cambiarTab(ControlHorarioTab t) {
    final bool recargar = (t == ControlHorarioTab.hoy) != (_tab == ControlHorarioTab.hoy);
    setState(() {
      _tab = t;
      _f = _f.copyWith(page: 0);
    });
    if (recargar) {
      _cargar();
    }
  }

  void _cambiarMes(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta);
      _jornadaId = null;
      _personaId = null;
    });
    _cargar();
  }

  void _filtros(ControlHorarioFiltrosEstado f) => setState(() => _f = f.copyWith(page: 0));

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ControlHorarioBloc, ControlHorarioState>(
      listenWhen: (ControlHorarioState a, ControlHorarioState b) => a.operacion != b.operacion,
      listener: onOperacion,
      builder: (BuildContext context, ControlHorarioState state) {
        final ControlHorarioPeriodo? p = state.periodo;
        final ControlHorarioDatosVista datos = ControlHorarioDatosVista.de(p, _tab, _f, _jornadaId, _personaId);
        final ResumenPersona? persona = datos.persona;
        return GestionLayout(
          toolbar: ControlHorarioToolbar(
            tab: _tab,
            mes: _mes,
            incidencias: p?.incidenciasPendientes ?? 0,
            onTab: _cambiarTab,
            onMes: _cambiarMes,
            onRefrescar: _cargar,
            onExcel: p == null ? null : () => ControlHorarioExport.excel(p),
            onPdfResumen: p == null ? null : () => ControlHorarioExport.pdfResumen(p),
            onRegistroPersona: p == null || persona == null
                ? null
                : () => ControlHorarioExport.registroJornada(periodo: p, personas: <ResumenPersona>[persona]),
            onRegistroPlantilla: p == null || p.resumenes.isEmpty
                ? null
                : () => ControlHorarioExport.registroJornada(periodo: p, personas: p.resumenes),
          ),
          filterBar: _tab == ControlHorarioTab.hoy
              ? null
              : ControlHorarioFiltros(
                  tab: _tab,
                  searchController: _search,
                  onSearch: (String v) => _filtros(_f.copyWith(query: v)),
                  soloIncidencias: _f.soloIncidencias,
                  onSoloIncidencias: (bool v) => _filtros(_f.copyWith(soloIncidencias: v)),
                  verResueltas: _f.verResueltas,
                  onVerResueltas: (bool v) => _filtros(_f.copyWith(verResueltas: v)),
                  onLimpiar: _f.activo
                      ? () {
                          _search.clear();
                          _filtros(const ControlHorarioFiltrosEstado());
                        }
                      : null,
                ),
          content: p == null
              ? ControlHorarioSinDatos(error: state.error, onRetry: _cargar)
              : ControlHorarioPestana(
                  tab: _tab,
                  periodo: p,
                  datos: datos,
                  filtros: _f,
                  recargando: state.recargando,
                  onFiltros: (ControlHorarioFiltrosEstado f) => setState(() => _f = f),
                  onJornada: (JornadaDia j) => setState(() => _jornadaId = j.id),
                  onPersona: (ResumenPersona r) => setState(() => _personaId = r.personal.id),
                ),
          detailPanel: ControlHorarioPanelDetalle(
            tab: _tab,
            periodo: p,
            datos: datos,
            mes: _mes,
            acciones: accionesJornada,
            onDia: (JornadaDia j) => setState(() {
              _jornadaId = j.id;
              _tab = ControlHorarioTab.jornadas;
            }),
          ),
          statusBar: GestionStatusBar(
            items: <String>[
              if (_tab == ControlHorarioTab.hoy)
                'Hoy ${JornadaFormato.fecha(DateTime.now())}'
              else
                JornadaFormato.mes(_mes),
              if (p != null) ...<String>[
                '${p.jornadas.length} jornadas',
                'Trabajado ${JornadaFormato.horas(p.trabajado)}',
                'Incidencias pendientes ${p.incidenciasPendientes}',
              ],
            ],
            pagination: datos.total == null
                ? null
                : GestionPagination(
                    page: _f.page,
                    pageSize: _f.pageSize,
                    totalItems: datos.total!,
                    onPageChanged: (int v) => setState(() => _f = _f.copyWith(page: v)),
                    onPageSizeChanged: (int v) => _filtros(_f.copyWith(pageSize: v)),
                  ),
          ),
        );
      },
    );
  }
}
