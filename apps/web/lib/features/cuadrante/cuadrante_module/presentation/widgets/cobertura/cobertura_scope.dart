import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/entities/personal_con_turnos_entity.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/dotaciones/domain/repositories/dotaciones_repository.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/plantilla_turno_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Proporciona un [CoberturaBloc] y lo recalcula cuando cambia el periodo,
/// los filtros o los turnos del cuadrante.
class CoberturaScope extends StatelessWidget {
  const CoberturaScope({required this.state, required this.mensual, required this.child, super.key});

  final CuadranteLoaded state;

  /// true = mes completo (calendario), false = semana (disponibilidad)
  final bool mensual;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CoberturaBloc>(
      create: (_) => CoberturaBloc(
        turnosRepository: getIt<TurnosRepository>(),
        dotacionesRepository: getIt<DotacionesRepository>(),
        plantillaRepository: getIt<PlantillaTurnoRepository>(),
        festivoRepository: getIt<ExcepcionFestivoRepository>(),
      ),
      child: _CoberturaLoader(state: state, mensual: mensual, child: child),
    );
  }
}

class _CoberturaLoader extends StatefulWidget {
  const _CoberturaLoader({required this.state, required this.mensual, required this.child});

  final CuadranteLoaded state;
  final bool mensual;
  final Widget child;

  @override
  State<_CoberturaLoader> createState() => _CoberturaLoaderState();
}

class _CoberturaLoaderState extends State<_CoberturaLoader> {
  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(_CoberturaLoader old) {
    super.didUpdateWidget(old);
    final CuadranteLoaded a = old.state;
    final CuadranteLoaded b = widget.state;
    final bool cambio = old.mensual != widget.mensual ||
        _desde(a, old.mensual) != _desde(b, widget.mensual) ||
        a.filter.contratoId != b.filter.contratoId ||
        a.filter.dotacionId != b.filter.dotacionId ||
        !identical(a.allPersonalConTurnos, b.allPersonalConTurnos);
    if (cambio) {
      _cargar();
    }
  }

  static DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _desde(CuadranteLoaded s, bool mensual) =>
      _soloFecha(mensual ? s.primerDiaMes : s.primerDiaSemana);

  static DateTime _hasta(CuadranteLoaded s, bool mensual) =>
      _soloFecha(mensual ? s.ultimoDiaMes : s.ultimoDiaSemana);

  void _cargar() {
    final CuadranteLoaded s = widget.state;
    context.read<CoberturaBloc>().add(
          CoberturaCargaSolicitada(
            desde: _desde(s, widget.mensual),
            hasta: _hasta(s, widget.mensual),
            personal: s.allPersonalConTurnos.map((PersonalConTurnosEntity p) => p.personal).toList(),
            contratoId: s.filter.contratoId,
            dotacionId: s.filter.dotacionId,
          ),
        );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
