import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame_controls.dart';
import 'package:ambutrack_web/features/informes/domain/informe_filtro.dart';
import 'package:ambutrack_web/features/informes/presentation/bloc/informe_bloc.dart';
import 'package:ambutrack_web/features/informes/presentation/bloc/satisfaccion_informe_bloc.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_bar_chart.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_body.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_scaffold.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_tabla.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/satisfaccion_comentarios_panel.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Informe de satisfacción del paciente.
///
/// Las encuestas las recoge la tripulación en el móvil al finalizar cada traslado
/// (plan: `docs/plans/encuestas_satisfaccion_paciente.md`).
class SatisfaccionPacientePage extends StatelessWidget {
  const SatisfaccionPacientePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SatisfaccionInformeBloc>(
      create: (_) =>
          getIt<SatisfaccionInformeBloc>()..add(InformeFiltroChanged(SatisfaccionInformeBloc.filtroInicial())),
      child: InformeScaffold<SatisfaccionInformeBloc, SatisfaccionInformeData>(
        title: 'Satisfacción del Paciente',
        icon: Icons.sentiment_satisfied_alt_outlined,
        filtrosBuilder: _filtros,
        statusBuilder: (SatisfaccionInformeData d) => <String>[
          '${d.informe.resumen.encuestas} encuestas respondidas',
          '${d.informe.resumen.rechazadas} sin respuesta',
          'NPS = % promotores (9-10) − % detractores (0-6)',
        ],
        impresion: (SatisfaccionInformeData d) => informeImpresion(satisfaccionColumnas(d.desglose), d.filas),
        contentBuilder: (SatisfaccionInformeData d) => _SatisfaccionView(data: d),
      ),
    );
  }

  static List<Widget> _filtros(
    InformeFiltro filtro,
    SatisfaccionInformeData? data,
    ValueChanged<InformeFiltro> onChanged,
  ) {
    return <Widget>[
      GestionCompactDropdown<String>(
        label: 'Desglose',
        width: 150,
        value: filtro.extra(SatisfaccionInformeBloc.kDesglose),
        options: <String?, String>{
          null: DesgloseSatisfaccion.mes.label,
          DesgloseSatisfaccion.vehiculo.name: DesgloseSatisfaccion.vehiculo.label,
        },
        onChanged: (String? v) => onChanged(filtro.conExtra(SatisfaccionInformeBloc.kDesglose, v)),
      ),
    ];
  }
}

class _SatisfaccionView extends StatelessWidget {
  const _SatisfaccionView({required this.data});

  final SatisfaccionInformeData data;

  @override
  Widget build(BuildContext context) {
    final bool porVehiculo = data.desglose == DesgloseSatisfaccion.vehiculo;
    return InformeBody(
      kpis: data.kpis,
      charts: <Widget>[
        InformeBarChart(
          title: 'Puntuación media por aspecto (1-5)',
          items: data.aspectos,
          color: AppColors.success,
          emptyMessage: 'Sin encuestas respondidas en el periodo',
        ),
        SatisfaccionComentariosPanel(comentarios: data.informe.comentarios),
      ],
      tablaTitulo: porVehiculo ? 'Satisfacción por vehículo' : 'Satisfacción por mes',
      tablaTrailing: '${data.filas.length} ${porVehiculo ? 'vehículos' : 'meses'}',
      tabla: InformeTabla<GrupoSatisfaccion>(
        // La clave fuerza a recrear la rejilla (orden) al cambiar de desglose
        key: ValueKey<DesgloseSatisfaccion>(data.desglose),
        columnas: satisfaccionColumnas(data.desglose),
        filas: data.filas,
        rowId: (GrupoSatisfaccion g) => g.clave,
        emptyMessage: 'No hay encuestas ni traslados finalizados en el periodo',
      ),
    );
  }
}

Comparable<Object> _num(double? v) => v ?? -1;

/// Columnas de la tabla (y del PDF) según el desglose
List<InformeColumna<GrupoSatisfaccion>> satisfaccionColumnas(DesgloseSatisfaccion desglose) {
  final bool porVehiculo = desglose == DesgloseSatisfaccion.vehiculo;
  return <InformeColumna<GrupoSatisfaccion>>[
    InformeColumna<GrupoSatisfaccion>(
      label: porVehiculo ? 'Vehículo' : 'Mes',
      flex: 2,
      negrita: true,
      texto: (GrupoSatisfaccion g) => porVehiculo ? g.etiqueta : SatisfaccionFormato.mes(g.clave),
      orden: (GrupoSatisfaccion g) => porVehiculo ? g.etiqueta : g.clave,
    ),
    InformeColumna<GrupoSatisfaccion>(
      label: 'Finalizados',
      numerica: true,
      texto: (GrupoSatisfaccion g) => '${g.finalizados}',
      orden: (GrupoSatisfaccion g) => g.finalizados,
    ),
    InformeColumna<GrupoSatisfaccion>(
      label: 'Encuestas',
      numerica: true,
      texto: (GrupoSatisfaccion g) => '${g.encuestas}',
      orden: (GrupoSatisfaccion g) => g.encuestas,
    ),
    InformeColumna<GrupoSatisfaccion>(
      label: 'Sin respuesta',
      numerica: true,
      texto: (GrupoSatisfaccion g) => '${g.rechazadas}',
      orden: (GrupoSatisfaccion g) => g.rechazadas,
    ),
    InformeColumna<GrupoSatisfaccion>(
      label: 'Tasa resp.',
      numerica: true,
      texto: (GrupoSatisfaccion g) => SatisfaccionFormato.porcentaje(g.tasaRespuesta),
      orden: (GrupoSatisfaccion g) => _num(g.tasaRespuesta),
    ),
    if (porVehiculo) ...<InformeColumna<GrupoSatisfaccion>>[
      _media('Puntualidad', (GrupoSatisfaccion g) => g.mediaPuntualidad),
      _media('Trato', (GrupoSatisfaccion g) => g.mediaTrato),
      _media('Confort', (GrupoSatisfaccion g) => g.mediaConfort),
      _media('Limpieza', (GrupoSatisfaccion g) => g.mediaLimpieza),
    ],
    _media('Media global', (GrupoSatisfaccion g) => g.mediaGlobal, negrita: true),
    InformeColumna<GrupoSatisfaccion>(
      label: 'NPS',
      numerica: true,
      negrita: true,
      texto: (GrupoSatisfaccion g) => SatisfaccionFormato.nps(g.nps),
      orden: (GrupoSatisfaccion g) => _num(g.nps),
    ),
  ];
}

InformeColumna<GrupoSatisfaccion> _media(
  String label,
  double? Function(GrupoSatisfaccion g) valor, {
  bool negrita = false,
}) {
  return InformeColumna<GrupoSatisfaccion>(
    label: label,
    numerica: true,
    negrita: negrita,
    texto: (GrupoSatisfaccion g) => SatisfaccionFormato.media(valor(g)),
    orden: (GrupoSatisfaccion g) => _num(valor(g)),
  );
}
