import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../domain/repositories/jt_recursos_repository.dart';
import '../../domain/repositories/jt_traslados_repository.dart';
import '../utils/jt_formato.dart';
import '../utils/jt_resumen_dia.dart';

class JtTrasladosState extends Equatable {
  const JtTrasladosState({
    required this.fecha,
    this.carga = CargaJefatura.cargando,
    this.traslados = const <TrasladoEntity>[],
    this.etiquetas = const <String, String>{},
    this.nombres = const <String, String>{},
    this.grupo,
    this.busqueda = '',
    this.error,
  });

  final DateTime fecha;
  final CargaJefatura carga;
  final List<TrasladoEntity> traslados;

  /// Etiqueta de vehículo y nombre de personal por ID
  final Map<String, String> etiquetas;
  final Map<String, String> nombres;

  /// Filtro por grupo de estado (null = todos)
  final GrupoTraslado? grupo;
  final String busqueda;
  final String? error;

  int contar(GrupoTraslado? g) => g == null ? traslados.length : traslados.where(g.contiene).length;

  /// Traslados filtrados por grupo y búsqueda (paciente, código, vehículo, conductor, origen/destino)
  List<TrasladoEntity> get visibles {
    final String q = busqueda.trim().toUpperCase();
    final GrupoTraslado? g = grupo;
    return traslados.where((TrasladoEntity t) {
      if (g != null && !g.contiene(t)) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      final String texto = <String?>[
        t.pacienteNombre,
        t.codigo,
        vehiculoTraslado(t, etiquetas),
        conductorTraslado(t, nombres),
        t.origen,
        t.destino,
      ].whereType<String>().join(' ').toUpperCase();
      return texto.contains(q);
    }).toList();
  }

  JtTrasladosState copyWith({
    DateTime? fecha,
    CargaJefatura? carga,
    List<TrasladoEntity>? traslados,
    Map<String, String>? etiquetas,
    Map<String, String>? nombres,
    GrupoTraslado? Function()? grupo,
    String? busqueda,
    String? error,
  }) {
    return JtTrasladosState(
      fecha: fecha ?? this.fecha,
      carga: carga ?? this.carga,
      traslados: traslados ?? this.traslados,
      etiquetas: etiquetas ?? this.etiquetas,
      nombres: nombres ?? this.nombres,
      grupo: grupo != null ? grupo() : this.grupo,
      busqueda: busqueda ?? this.busqueda,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[fecha, carga, traslados, etiquetas, nombres, grupo, busqueda, error];
}

/// Traslados de un día con filtro por estado y búsqueda
class JtTrasladosCubit extends Cubit<JtTrasladosState> {
  JtTrasladosCubit(this._traslados, this._recursos) : super(JtTrasladosState(fecha: _hoy()));

  final JtTrasladosRepository _traslados;
  final JtRecursosRepository _recursos;

  static DateTime _hoy() {
    final DateTime n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> cargar() async {
    try {
      final bool conCatalogos = state.etiquetas.isEmpty;
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _traslados.getByFecha(state.fecha),
        if (conCatalogos) _recursos.getVehiculos(),
        if (conCatalogos) _recursos.getPersonalActivo(),
      ]);
      if (isClosed) {
        return;
      }
      final List<TrasladoEntity> lista = List<TrasladoEntity>.of(r[0] as List<TrasladoEntity>)..sort(compararPorHora);
      emit(
        state.copyWith(
          carga: CargaJefatura.listo,
          traslados: lista,
          etiquetas: conCatalogos ? etiquetasVehiculos(r[1] as List<VehiculoEntity>) : null,
          nombres: conCatalogos ? nombresPersonal(r[2] as List<TPersonalEntity>) : null,
        ),
      );
    } catch (e) {
      debugPrint('❌ [JtTrasladosCubit] Error al cargar: $e');
      if (!isClosed) {
        emit(state.copyWith(carga: CargaJefatura.error, error: 'No se han podido cargar los traslados.'));
      }
    }
  }

  /// Día anterior (-1) o siguiente (+1)
  Future<void> cambiarDia(int dias) async {
    final DateTime f = state.fecha;
    emit(state.copyWith(fecha: DateTime(f.year, f.month, f.day + dias), carga: CargaJefatura.cargando));
    await cargar();
  }

  Future<void> irAHoy() async {
    emit(state.copyWith(fecha: _hoy(), carga: CargaJefatura.cargando));
    await cargar();
  }

  void elegirGrupo(GrupoTraslado? grupo) => emit(state.copyWith(grupo: () => grupo));

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));
}
