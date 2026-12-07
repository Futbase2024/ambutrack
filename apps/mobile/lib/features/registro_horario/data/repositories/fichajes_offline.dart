import 'dart:convert';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/services/cola_offline_service.dart';
import '../../../../core/services/sincronizacion_offline_service.dart';

/// Fichajes sin conexión: reenvío desde la cola y copia local de los últimos
/// fichajes, para saber si el empleado está dentro o fuera sin red.
class FichajesOffline implements ProcesadorOffline {
  FichajesOffline(this._dataSource);

  static const String tipoOperacion = 'fichaje';
  static const String _nombreBox = 'cache_fichajes';
  static const int _maxEnCache = 10;

  final RegistroHorarioDataSource _dataSource;
  Box<String>? _box;

  @override
  String get tipo => tipoOperacion;

  @override
  Future<void> enviar(Map<String, dynamic> payload) =>
      registrarOnline(RegistroHorarioEntity.fromJson(payload));

  /// Alta en el servidor con el id y la hora del propio fichaje
  Future<RegistroHorarioEntity> registrarOnline(RegistroHorarioEntity r) {
    if (r.tipo.toLowerCase() == 'entrada') {
      return _dataSource.registrarEntrada(
        personalId: r.personalId,
        id: r.id,
        fechaHora: r.fechaHora,
        nombrePersonal: r.nombrePersonal,
        ubicacion: r.ubicacion,
        latitud: r.latitud,
        longitud: r.longitud,
        precisionGps: r.precisionGps,
        vehiculoId: r.vehiculoId,
        vehiculoMatricula: r.vehiculoMatricula,
        notas: r.notas,
      );
    }
    return _dataSource.registrarSalida(
      personalId: r.personalId,
      id: r.id,
      fechaHora: r.fechaHora,
      nombrePersonal: r.nombrePersonal,
      ubicacion: r.ubicacion,
      latitud: r.latitud,
      longitud: r.longitud,
      precisionGps: r.precisionGps,
      vehiculoId: r.vehiculoId,
      vehiculoMatricula: r.vehiculoMatricula,
      notas: r.notas,
    );
  }

  /// Fichajes de [personalId] que siguen en la cola
  static List<RegistroHorarioEntity> pendientes(SincronizacionOfflineService offline, String personalId) {
    return offline
        .operacionesDe(tipoOperacion)
        .where((OperacionPendiente op) => op.clave == personalId)
        .map((OperacionPendiente op) => RegistroHorarioEntity.fromJson(op.payload))
        .toList();
  }

  /// Une servidor (o copia local) y cola, sin repetidos, del más reciente al más antiguo
  static List<RegistroHorarioEntity> combinar(List<RegistroHorarioEntity> base, List<RegistroHorarioEntity> cola) {
    final Map<String, RegistroHorarioEntity> porId = <String, RegistroHorarioEntity>{
      for (final RegistroHorarioEntity r in <RegistroHorarioEntity>[...base, ...cola]) r.id: r,
    };
    return porId.values.toList()
      ..sort((RegistroHorarioEntity a, RegistroHorarioEntity b) => b.fechaHora.compareTo(a.fechaHora));
  }

  Future<void> guardarCopia(String personalId, List<RegistroHorarioEntity> registros) async {
    try {
      final Box<String> box = await _abrir();
      final List<Map<String, dynamic>> json =
          registros.take(_maxEnCache).map((RegistroHorarioEntity r) => r.toJson()).toList();
      await box.put(personalId, jsonEncode(json));
    } catch (e) {
      debugPrint('⚠️ [FichajesOffline] No se pudo guardar la copia local: $e');
    }
  }

  Future<List<RegistroHorarioEntity>> leerCopia(String personalId) async {
    try {
      final String? raw = (await _abrir()).get(personalId);
      if (raw == null) {
        return const <RegistroHorarioEntity>[];
      }
      return (jsonDecode(raw) as List<dynamic>)
          .map((dynamic j) => RegistroHorarioEntity.fromJson(Map<String, dynamic>.from(j as Map)))
          .toList();
    } catch (e) {
      debugPrint('⚠️ [FichajesOffline] No se pudo leer la copia local: $e');
      return const <RegistroHorarioEntity>[];
    }
  }

  Future<Box<String>> _abrir() async => _box ??= await Hive.openBox<String>(_nombreBox);
}
