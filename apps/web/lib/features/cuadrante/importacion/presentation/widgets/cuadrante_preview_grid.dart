import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/traductor_codigos.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importacion_formato.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

const double _anchoNombre = 260;
const double _anchoDia = 30;
const double _altoFila = 26;

/// Rejilla persona × día con lo que se va a importar (mismo aspecto que la hoja)
class CuadrantePreviewGrid extends StatelessWidget {
  const CuadrantePreviewGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final ImportacionCuadranteState state = context.watch<ImportacionCuadranteCubit>().state;
    final DatosImportacionCuadrante? datos = state.datos;
    final HojaCuadrante? hoja = state.hoja;
    if (datos == null || hoja == null) {
      return const SizedBox.shrink();
    }
    final TraductorCodigos traductor = ImportacionCuadranteCubit.traductorDe(datos, state.asignaciones);
    final int dias = DateTime(state.anio, state.mes + 1, 0).day.clamp(1, hoja.numeroDias);
    final Map<String, String> nombres = <String, String>{
      for (final PersonaImportableEntity p in datos.personal) p.id: p.nombreCompleto.toUpperCase(),
    };
    final Map<String, String> matriculas = <String, String>{
      for (final VehiculoImportableEntity v in datos.vehiculos) v.id: v.matricula,
    };
    final List<FilaCuadrante> filas = hoja.filas
        .where((FilaCuadrante f) => state.seleccion.containsKey(f.filaExcel))
        .toList();

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _anchoNombre + _anchoDia * dias,
          child: Column(
            children: <Widget>[
              _FilaCabecera(anio: state.anio, mes: state.mes, dias: dias),
              Expanded(
                child: ListView.builder(
                  itemCount: filas.length,
                  itemExtent: _altoFila,
                  itemBuilder: (BuildContext context, int i) {
                    final String id = state.seleccion[filas[i].filaExcel]!;
                    return _FilaPreview(
                      nombre: nombres[id] ?? filas[i].nombre,
                      matricula: matriculas[state.vehiculos[id]],
                      turnosExistentes: state.turnosExistentes[id] ?? 0,
                      celdas: <CeldaTraducida>[
                        for (int d = 1; d <= dias; d++) traductor.traducir(filas[i].codigos[d] ?? ''),
                      ],
                      dudosos: filas[i].diasDudosos,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaCabecera extends StatelessWidget {
  const _FilaCabecera({required this.anio, required this.mes, required this.dias});

  final int anio;
  final int mes;
  final int dias;

  @override
  Widget build(BuildContext context) {
    const TextStyle estilo = TextStyle(
      fontSize: AppSizes.fontXs,
      fontWeight: FontWeight.w700,
      color: AppColors.gray700,
    );
    return Container(
      height: 36,
      color: AppColors.tableHeaderBg,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: _anchoNombre,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSizes.spacingSmall),
              child: Text(ImportacionFormato.mes(anio, mes).toUpperCase(), style: estilo),
            ),
          ),
          for (int d = 1; d <= dias; d++)
            Container(
              width: _anchoDia,
              color: ImportacionFormato.esFinDeSemana(anio, mes, d) ? AppColors.gray200 : null,
              alignment: Alignment.center,
              child: Text(
                '${ImportacionFormato.letraDia(anio, mes, d)}\n$d',
                textAlign: TextAlign.center,
                style: estilo,
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaPreview extends StatelessWidget {
  const _FilaPreview({
    required this.nombre,
    required this.matricula,
    required this.turnosExistentes,
    required this.celdas,
    required this.dudosos,
  });

  final String nombre;

  /// Vehículo elegido para sus turnos (null = sin vehículo)
  final String? matricula;
  final int turnosExistentes;
  final List<CeldaTraducida> celdas;

  /// Días que la IA no leyó con seguridad (solo en importación desde foto)
  final Set<int> dudosos;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: _anchoNombre,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.spacingSmall),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      nombre,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (matricula != null)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSizes.spacingXs),
                      child: Text(
                        matricula!,
                        style: const TextStyle(fontSize: AppSizes.fontXs, color: AppColors.gray500),
                      ),
                    ),
                  if (turnosExistentes > 0)
                    Tooltip(
                      message: 'Ya tiene $turnosExistentes turnos este mes: se sustituirán',
                      child: const Icon(Icons.swap_horiz, size: AppSizes.iconSmall, color: AppColors.warning),
                    ),
                ],
              ),
            ),
          ),
          for (int i = 0; i < celdas.length; i++) _Celda(celda: celdas[i], dudoso: dudosos.contains(i + 1)),
        ],
      ),
    );
  }
}

class _Celda extends StatelessWidget {
  const _Celda({required this.celda, required this.dudoso});

  final CeldaTraducida celda;
  final bool dudoso;

  @override
  Widget build(BuildContext context) {
    final (Color fondo, Color texto) = ImportacionFormato.colorCelda(celda);
    final Widget contenido = Container(
      width: _anchoDia - 2,
      margin: const EdgeInsets.all(1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(3),
        border: dudoso ? Border.all(color: AppColors.warning, width: 2) : null,
      ),
      child: FittedBox(
        child: Text(
          ImportacionFormato.textoCelda(celda),
          style: TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w700, color: texto),
        ),
      ),
    );
    return dudoso ? Tooltip(message: 'Lectura dudosa: compruébala con la foto', child: contenido) : contenido;
  }
}
