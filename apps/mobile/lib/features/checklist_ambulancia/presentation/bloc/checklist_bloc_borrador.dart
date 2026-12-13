part of 'checklist_bloc.dart';

/// Resultados con los que arranca un checklist nuevo: todos los elementos en
/// OK, salvo los de [noAplican] (por nombre), que arrancan en N/A.
@visibleForTesting
Map<int, ResultadoItem> resultadosIniciales(List<ItemChecklistEntity> items, Set<String> noAplican) {
  return <int, ResultadoItem>{
    for (var i = 0; i < items.length; i++)
      i: noAplican.contains(items[i].itemNombre) ? ResultadoItem.noAplica : ResultadoItem.presente,
  };
}

/// Datos del usuario y generales recibidos en el evento `guardarChecklist`
class _DatosGuardado {
  const _DatosGuardado({
    required this.kilometraje,
    required this.empresaId,
    required this.realizadoPor,
    required this.realizadoPorNombre,
    this.observacionesGenerales,
    this.firmaUrl,
  });

  final double kilometraje;
  final String empresaId;
  final String realizadoPor;
  final String realizadoPorNombre;
  final String? observacionesGenerales;
  final String? firmaUrl;
}

/// Checklist en edición (copia de los datos del estado `creandoChecklist`)
class _Borrador {
  const _Borrador({
    required this.vehiculoId,
    required this.tipo,
    required this.items,
    required this.resultados,
    required this.observaciones,
  });

  final String vehiculoId;
  final TipoChecklist tipo;
  final List<ItemChecklistEntity> items;
  final Map<int, ResultadoItem> resultados;
  final Map<int, String> observaciones;

  /// Devuelve el mensaje de validación o null si el borrador es válido
  String? validar() {
    if (resultados.length != items.length) {
      debugPrint(
        '❌ ChecklistBloc: No todos los items están verificados - '
        '${resultados.length}/${items.length}',
      );
      return 'Debes verificar todos los items antes de guardar (${resultados.length}/${items.length})';
    }

    // Validar observaciones en items que faltan o están dañados
    for (var i = 0; i < items.length; i++) {
      final String? observacion = observaciones[i];
      if ((resultados[i]?.esIncidencia ?? false) && (observacion == null || observacion.trim().isEmpty)) {
        debugPrint('❌ ChecklistBloc: Falta observación en item con incidencia $i');
        return 'Describe qué falta o qué ocurre en «${items[i].itemNombre}».';
      }
    }
    return null;
  }

  /// Construye la entidad a guardar con los resultados y los datos del usuario
  ChecklistVehiculoEntity construir(_DatosGuardado datos, Uuid uuid) {
    final List<ItemChecklistEntity> itemsConResultado = <ItemChecklistEntity>[
      for (var i = 0; i < items.length; i++)
        ItemChecklistEntity(
          id: uuid.v4(),
          checklistId: '', // Se establecerá al crear el checklist
          categoria: items[i].categoria,
          itemNombre: items[i].itemNombre,
          cantidadRequerida: items[i].cantidadRequerida,
          resultado: resultados[i]!,
          observaciones: observaciones[i],
          orden: items[i].orden,
          createdAt: DateTime.now(),
        ),
    ];

    // Calcular estadísticas
    final int itemsPresentes = itemsConResultado.where((item) => item.resultado == ResultadoItem.presente).length;
    final int itemsAusentes = itemsConResultado.where((item) => item.resultado.esIncidencia).length;

    return ChecklistVehiculoEntity(
      id: uuid.v4(),
      vehiculoId: vehiculoId,
      realizadoPor: datos.realizadoPor,
      realizadoPorNombre: datos.realizadoPorNombre,
      fechaRealizacion: DateTime.now(),
      tipo: tipo,
      kilometraje: datos.kilometraje,
      items: itemsConResultado,
      itemsPresentes: itemsPresentes,
      itemsAusentes: itemsAusentes,
      checklistCompleto: itemsAusentes == 0,
      observacionesGenerales: datos.observacionesGenerales,
      firmaUrl: datos.firmaUrl,
      empresaId: datos.empresaId,
      createdAt: DateTime.now(),
    );
  }
}
