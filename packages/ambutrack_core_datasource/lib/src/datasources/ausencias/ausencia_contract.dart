import 'dart:typed_data';

import 'entities/ausencia_entity.dart';

/// Contrato abstracto para el DataSource de Ausencias
abstract class AusenciaDataSource {
  /// Obtiene todas las ausencias
  Future<List<AusenciaEntity>> getAll();

  /// Obtiene ausencias por personal
  Future<List<AusenciaEntity>> getByPersonal(String idPersonal);

  /// Obtiene ausencias por estado
  Future<List<AusenciaEntity>> getByEstado(EstadoAusencia estado);

  /// Obtiene ausencias en un rango de fechas
  Future<List<AusenciaEntity>> getByRangoFechas({
    required DateTime fechaInicio,
    required DateTime fechaFin,
  });

  /// Ausencias pendientes o aprobadas que cubren el día [fecha]
  /// (empiezan ese día o antes y terminan ese día o después)
  Future<List<AusenciaEntity>> getVigentesEn(DateTime fecha);

  /// Turnos (activos y no iniciados) de [idPersonal] entre [desde] y [hasta] que se
  /// anularán al aprobar una ausencia o vacaciones en esas fechas
  Future<int> contarTurnosQueAnula({
    required String idPersonal,
    required DateTime desde,
    required DateTime hasta,
  });

  /// Motivo de la ausencia o vacaciones APROBADA del usuario autenticado hoy
  /// (hora de Madrid), o null si hoy trabaja. Se consulta antes de iniciar turno.
  Future<String?> getMotivoAusenciaHoy();

  /// Obtiene una ausencia por ID
  Future<AusenciaEntity> getById(String id);

  /// Crea una nueva ausencia
  Future<AusenciaEntity> create(AusenciaEntity ausencia);

  /// Actualiza una ausencia existente
  Future<AusenciaEntity> update(AusenciaEntity ausencia);

  /// Aprueba una ausencia
  Future<AusenciaEntity> aprobar({
    required String idAusencia,
    required String aprobadoPor,
    String? observaciones,
  });

  /// Rechaza una ausencia
  Future<AusenciaEntity> rechazar({
    required String idAusencia,
    required String aprobadoPor,
    String? observaciones,
  });

  /// Elimina (soft delete) una ausencia
  Future<void> delete(String id);

  /// Stream de cambios en ausencias (real-time)
  Stream<List<AusenciaEntity>> watchAll();

  /// Stream de cambios en ausencias de un personal específico
  Stream<List<AusenciaEntity>> watchByPersonal(String idPersonal);

  /// Sube un justificante (PDF o imagen) al bucket privado `justificantes-ausencias`
  /// con la ruta `{empresa}/{personal}/{ausencia}/{archivo}` y devuelve la ruta
  Future<String> subirJustificante({
    required String empresaId,
    required String personalId,
    required String ausenciaId,
    required Uint8List bytes,
    required String nombreArchivo,
  });

  /// URL firmada temporal para ver un justificante
  Future<String> getUrlJustificante(String path, {int expiresInSeconds = 3600});
}
