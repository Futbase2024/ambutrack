import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/disponibilidad/disponibilidad_celda.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/disponibilidad/disponibilidad_matriz_filas.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Matriz semanal: franjas (plegables) → dotaciones × días
class DisponibilidadMatriz extends StatefulWidget {
  const DisponibilidadMatriz({required this.periodo, required this.state, super.key});

  final CoberturaPeriodo periodo;
  final CoberturaState state;

  @override
  State<DisponibilidadMatriz> createState() => _DisponibilidadMatrizState();
}

class _DisponibilidadMatrizState extends State<DisponibilidadMatriz> {
  final Set<TipoTurno> _plegadas = <TipoTurno>{};

  static const List<TipoTurno> _orden = <TipoTurno>[...kFranjasPrincipales, TipoTurno.personalizado];

  void _seleccionar(DateTime fecha, [String? dotacionId]) =>
      context.read<CoberturaBloc>().add(CoberturaSeleccionCambiada(fecha: fecha, dotacionId: dotacionId));

  bool _esSeleccion(DateTime fecha, String? dotacionId) {
    final DateTime? f = widget.state.fechaSeleccionada;
    return f != null && f == fecha && widget.state.dotacionSeleccionada == dotacionId;
  }

  @override
  Widget build(BuildContext context) {
    final CoberturaPeriodo p = widget.periodo;
    final List<CoberturaDia> dias = p.dias;
    final bool haySinDotacion = p.turnosSinDotacion > 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        children: <Widget>[
          MatrizCabecera(dias: dias),
          Expanded(
            child: ListView(
              children: <Widget>[
                for (final TipoTurno franja in _orden)
                  if (p.dotaciones.any((DotacionEntity d) => p.franjas[d.id] == franja))
                    MatrizGrupo(
                      franja: franja,
                      dotaciones: p.dotaciones.where((DotacionEntity d) => p.franjas[d.id] == franja).toList(),
                      dias: dias,
                      plegada: _plegadas.contains(franja),
                      onToggle: () => setState(
                        () => _plegadas.contains(franja) ? _plegadas.remove(franja) : _plegadas.add(franja),
                      ),
                      esSeleccion: _esSeleccion,
                      onSeleccionar: _seleccionar,
                    ),
                if (haySinDotacion) MatrizFilaSinDotacion(dias: dias),
              ],
            ),
          ),
          MatrizFila(
            fondo: AppColors.gray50,
            nombre: const Text(
              'TOTAL',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.gray900),
            ),
            celdas: <Widget>[
              for (final CoberturaDia d in dias)
                DisponibilidadCelda(
                  celda: d.total,
                  diaPlanificado: d.planificado,
                  destacada: true,
                  seleccionada: _esSeleccion(d.fecha, null),
                  onTap: () => _seleccionar(d.fecha),
                ),
            ],
            total: DisponibilidadTotalCelda(celda: p.total),
          ),
        ],
      ),
    );
  }
}

/// Cabecera con los días de la semana
class MatrizCabecera extends StatelessWidget {
  const MatrizCabecera({required this.dias, super.key});

  final List<CoberturaDia> dias;

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = DateTime.now();
    const TextStyle estilo = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray700);
    return MatrizFila(
      alto: 48,
      fondo: AppColors.tableHeaderBg,
      nombre: const Text('Franja / Dotación', style: estilo),
      celdas: <Widget>[
        for (final CoberturaDia d in dias)
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                '${CoberturaEstilos.diasCortos[d.fecha.weekday - 1]} ${d.fecha.day}',
                style: estilo.copyWith(
                  color: d.fecha.year == hoy.year && d.fecha.month == hoy.month && d.fecha.day == hoy.day
                      ? AppColors.primary
                      : AppColors.gray700,
                ),
              ),
              if (d.festivo != null)
                Tooltip(
                  message: d.festivo,
                  child: const Icon(Icons.celebration_outlined, size: 12, color: AppColors.turnoMorado),
                ),
            ],
          ),
      ],
      total: const Center(child: Text('Semana', style: estilo)),
    );
  }
}
