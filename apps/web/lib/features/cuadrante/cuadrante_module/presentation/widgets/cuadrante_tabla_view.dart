import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/entities/personal_con_turnos_entity.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cuadrante_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cuadrante_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_dia_cell.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_persona_cell.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_resumen_semana_cell.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_tabla_header.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_tabla_utils.dart';
import 'package:ambutrack_web/features/cuadrante/dotaciones/domain/repositories/dotaciones_repository.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/turnos/data/services/indisponibilidad_personal_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_bloc.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

/// Vista de tabla semanal del cuadrante.
///
/// Filas de altura fija: persona · 7 días · resumen semanal. Las dotaciones
/// se cargan aquí (como en la barra de filtros) para calcular la cobertura.
class CuadranteTablaView extends StatefulWidget {
  const CuadranteTablaView({required this.state, super.key});

  final CuadranteLoaded state;

  @override
  State<CuadranteTablaView> createState() => _CuadranteTablaViewState();
}

class _CuadranteTablaViewState extends State<CuadranteTablaView> {
  List<DotacionEntity>? _dotaciones;

  /// Ausencias y vacaciones aprobadas de la semana visible, por persona
  Map<String, List<PeriodoIndisponibilidad>> _ausencias = const <String, List<PeriodoIndisponibilidad>>{};

  /// Festivos activos (todos, incluidos los anuales)
  List<ExcepcionFestivoEntity> _festivos = const <ExcepcionFestivoEntity>[];

  @override
  void initState() {
    super.initState();
    _cargarDotaciones();
    _cargarAusencias();
    _cargarFestivos();
  }

  @override
  void didUpdateWidget(CuadranteTablaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.primerDiaSemana != widget.state.primerDiaSemana) {
      _cargarAusencias();
    }
  }

  Future<void> _cargarFestivos() async {
    try {
      final List<ExcepcionFestivoEntity> festivos = await getIt<ExcepcionFestivoRepository>().getActivas();
      if (mounted) {
        setState(() => _festivos = festivos);
      }
    } catch (e) {
      debugPrint('❌ CuadranteTabla: error al cargar festivos para las guardias: $e');
    }
  }

  /// Festivos de la semana visible: fecha 00:00 → nombre
  Map<DateTime, String> _festivosSemana() {
    return <DateTime, String>{
      for (final DateTime dia in diasDeSemana(widget.state.primerDiaSemana))
        for (final ExcepcionFestivoEntity f in _festivos)
          if (f.esFestivoActivo && f.aplicaEn(dia)) dia: f.nombre,
    };
  }

  Future<void> _cargarAusencias() async {
    final DateTime lunes = widget.state.primerDiaSemana;
    try {
      final List<PeriodoIndisponibilidad> periodos = await IndisponibilidadPersonalLoader().cargarEnRango(
        desde: lunes,
        hasta: lunes.add(const Duration(days: 6)),
      );
      if (mounted && widget.state.primerDiaSemana == lunes) {
        final Map<String, List<PeriodoIndisponibilidad>> porPersona = <String, List<PeriodoIndisponibilidad>>{};
        for (final PeriodoIndisponibilidad p in periodos) {
          porPersona.putIfAbsent(p.idPersonal, () => <PeriodoIndisponibilidad>[]).add(p);
        }
        setState(() => _ausencias = porPersona);
      }
    } catch (e) {
      debugPrint('❌ CuadranteTabla: error al cargar ausencias de la semana: $e');
    }
  }

  Future<void> _cargarDotaciones() async {
    try {
      final List<DotacionEntity> todas = await getIt<DotacionesRepository>().getAll();
      if (mounted) {
        setState(() => _dotaciones = todas.where((DotacionEntity d) => d.activo).toList());
      }
    } catch (e) {
      debugPrint('❌ CuadranteTabla: error al cargar dotaciones para la cobertura: $e');
      if (mounted) {
        setState(() => _dotaciones = const <DotacionEntity>[]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TurnosBloc, TurnosState>(
      listener: (BuildContext context, TurnosState turnosState) {
        if (turnosState is TurnosOperationSuccess) {
          debugPrint('✅ Operación de turno exitosa, refrescando cuadrante...');
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.read<CuadranteBloc>().add(const CuadranteRefreshRequested());
            }
          });
        }
      },
      child: widget.state.personalConTurnos.isEmpty
          ? const _TablaVacia()
          : _Tabla(state: widget.state, dotaciones: _dotaciones, ausencias: _ausencias, festivos: _festivosSemana()),
    );
  }
}

class _Tabla extends StatelessWidget {
  const _Tabla({required this.state, required this.dotaciones, required this.ausencias, required this.festivos});

  final CuadranteLoaded state;
  final List<DotacionEntity>? dotaciones;
  final Map<String, List<PeriodoIndisponibilidad>> ausencias;

  /// Festivos de la semana (fecha 00:00 → nombre)
  final Map<DateTime, String> festivos;

  @override
  Widget build(BuildContext context) {
    final Map<String, String> nombresDotacion = <String, String>{
      for (final DotacionEntity d in dotaciones ?? const <DotacionEntity>[]) d.id: d.nombre,
    };

    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.paddingSmall),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          border: Border.all(color: AppColors.gray200),
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CuadranteTablaHeader(state: state, dotaciones: dotaciones, festivos: festivos),
            Expanded(
              child: ListView.builder(
                physics: const ClampingScrollPhysics(),
                itemCount: state.personalConTurnos.length,
                itemExtent: CuadranteTablaMedidas.altoFila,
                itemBuilder: (BuildContext context, int i) => _FilaPersona(
                  persona: state.personalConTurnos[i],
                  state: state,
                  nombresDotacion: nombresDotacion,
                  festivos: festivos,
                  ausencias: ausencias[state.personalConTurnos[i].personal.id] ?? const <PeriodoIndisponibilidad>[],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaPersona extends StatelessWidget {
  const _FilaPersona({
    required this.persona,
    required this.state,
    required this.nombresDotacion,
    required this.festivos,
    required this.ausencias,
  });

  final PersonalConTurnosEntity persona;
  final CuadranteLoaded state;
  final Map<String, String> nombresDotacion;
  final Map<DateTime, String> festivos;

  /// Ausencias de esta persona en la semana
  final List<PeriodoIndisponibilidad> ausencias;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: CuadranteTablaMedidas.anchoPersonal,
            child: CuadrantePersonaCell(persona: persona, nombresDotacion: nombresDotacion),
          ),
          for (final DateTime dia in diasDeSemana(state.primerDiaSemana))
            Expanded(
              child: CuadranteDiaCell(
                persona: persona,
                dia: dia,
                state: state,
                guardia: esDiaDeGuardia(dia, festivos),
                ausencia: ausencias.where((PeriodoIndisponibilidad p) => p.contieneDia(dia)).firstOrNull,
              ),
            ),
          SizedBox(
            width: CuadranteTablaMedidas.anchoSemana,
            child: CuadranteResumenSemanaCell(persona: persona, lunes: state.primerDiaSemana),
          ),
        ],
      ),
    );
  }
}

class _TablaVacia extends StatelessWidget {
  const _TablaVacia();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingXl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.people_outline, size: 64, color: AppColors.textSecondaryLight),
            const SizedBox(height: AppSizes.spacing),
            Text(
              'No hay personal disponible',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimaryLight),
            ),
            const SizedBox(height: AppSizes.spacingSmall),
            Text(
              'Ajusta los filtros o agrega personal al sistema',
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondaryLight),
            ),
          ],
        ),
      ),
    );
  }
}
