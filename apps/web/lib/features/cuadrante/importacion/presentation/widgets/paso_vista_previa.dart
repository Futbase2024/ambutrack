import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/cuadrante_preview_grid.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 3: resumen, códigos desconocidos y rejilla con lo que se va a importar
class PasoVistaPrevia extends StatelessWidget {
  const PasoVistaPrevia({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      builder: (BuildContext context, ImportacionCuadranteState state) {
        final PropuestaImportacion? propuesta = state.propuesta;
        if (propuesta == null || state.operacion == OperacionImportacion.cargando) {
          return const AppLoadingIndicator(message: 'Preparando la vista previa...');
        }
        final int sustituidos = state.turnosExistentes.values.fold<int>(0, (int a, int b) => a + b);
        return Padding(
          padding: const EdgeInsets.all(AppSizes.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: AppSizes.spacingMedium,
                runSpacing: AppSizes.spacingSmall,
                children: <Widget>[
                  _Kpi(titulo: 'Personas', valor: propuesta.personalIds.length, color: AppColors.primary),
                  _Kpi(titulo: 'Turnos', valor: propuesta.turnos.length, color: AppColors.info),
                  _Kpi(titulo: 'Ausencias', valor: propuesta.ausencias.length, color: AppColors.warning),
                  _Kpi(titulo: 'Turnos que se sustituyen', valor: sustituidos, color: AppColors.gray600),
                  _Kpi(titulo: 'Códigos sin asignar', valor: state.codigosPendientes.length, color: AppColors.error),
                  if (state.desdeFoto)
                    _Kpi(
                      titulo: 'Celdas dudosas (borde ámbar)',
                      valor: state.hoja?.totalDudosos ?? 0,
                      color: AppColors.warning,
                    ),
                ],
              ),
              if (state.codigosPendientes.isNotEmpty) _CodigosPendientes(state: state),
              const SizedBox(height: AppSizes.spacingMedium),
              const Expanded(child: CuadrantePreviewGrid()),
            ],
          ),
        );
      },
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.titulo, required this.valor, required this.color});

  final String titulo;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding, vertical: AppSizes.spacingSmall),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$valor',
            style: TextStyle(fontSize: AppSizes.fontLarge, fontWeight: FontWeight.w700, color: color),
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          Text(
            titulo,
            style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray700),
          ),
        ],
      ),
    );
  }
}

/// Lista de códigos desconocidos con un desplegable para decir qué son
class _CodigosPendientes extends StatelessWidget {
  const _CodigosPendientes({required this.state});

  final ImportacionCuadranteState state;

  static const String _libre = 'libre';

  List<AppSearchableDropdownItem<String>> _opciones() {
    final DatosImportacionCuadrante? datos = state.datos;
    return <AppSearchableDropdownItem<String>>[
      const AppSearchableDropdownItem<String>(value: _libre, label: 'Libre (no crear nada)'),
      for (final CodigoCuadranteEntity c in datos?.codigosTurno ?? const <CodigoCuadranteEntity>[])
        AppSearchableDropdownItem<String>(value: 't:${c.id}:${c.codigo}', label: 'Turno ${c.codigo} · ${c.nombre}'),
      for (final CodigoCuadranteEntity c in datos?.codigosAusencia ?? const <CodigoCuadranteEntity>[])
        AppSearchableDropdownItem<String>(value: 'a:${c.id}:${c.codigo}', label: 'Ausencia ${c.codigo} · ${c.nombre}'),
    ];
  }

  static CeldaTraducida _destino(String valor) {
    if (valor == _libre) {
      return const CeldaLibre();
    }
    final List<String> partes = valor.split(':');
    final String codigo = partes.sublist(2).join(':');
    return partes.first == 't'
        ? CeldaTurno(plantillaId: partes[1], codigo: codigo)
        : CeldaAusencia(tipoAusenciaId: partes[1], codigo: codigo);
  }

  @override
  Widget build(BuildContext context) {
    final List<AppSearchableDropdownItem<String>> opciones = _opciones();
    final List<CeldaPendiente> celdas = state.propuesta?.desconocidas ?? const <CeldaPendiente>[];
    return Container(
      margin: const EdgeInsets.only(top: AppSizes.spacingMedium),
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(AppSizes.radius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Códigos que no corresponden a ninguna plantilla de turno ni tipo de ausencia. Indica qué son:',
            style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.gray900),
          ),
          for (final String codigo in state.codigosPendientes)
            Padding(
              padding: const EdgeInsets.only(top: AppSizes.spacingSmall),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 380,
                    child: Text(
                      '"$codigo" · ${celdas.where((CeldaPendiente c) => c.codigo == codigo).length} celdas '
                      '(${celdas.firstWhere((CeldaPendiente c) => c.codigo == codigo).nombre}…)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(
                    width: 360,
                    child: AppSearchableDropdown<String>(
                      value: null,
                      items: opciones,
                      hint: 'Elegir qué es...',
                      searchHint: 'Buscar código...',
                      onChanged: (String? v) {
                        if (v != null) {
                          context.read<ImportacionCuadranteCubit>().asignarCodigo(codigo, _destino(v));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
