import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato del repositorio de caducidades
///
/// Gestiona el acceso a stock con caducidades y reposiciones
abstract class CaducidadesRepository {
  /// Obtiene stock de un vehículo filtrado por estado de caducidad
  ///
  /// [vehiculoId] ID del vehículo
  /// [estadoCaducidad] Filtro opcional: null = todos, 'ok', 'proximo', 'critico', 'caducado'
  Future<List<StockVehiculoEntity>> getStockConCaducidades({
    required String vehiculoId,
    String? estadoCaducidad,
  });

  /// Solicita reposición de un item caducado/próximo a caducar
  ///
  /// Crea una solicitud (`solicitudes_reposicion`) que llega a los jefes de mantenimiento
  /// [vehiculoId] ID del vehículo
  /// [productoId] ID del producto
  /// [cantidadSolicitada] Cantidad a reponer
  /// [motivo] Motivo de la solicitud
  /// [usuarioId] ID del usuario que solicita
  Future<void> solicitarReposicion({
    required String vehiculoId,
    required String productoId,
    required int cantidadSolicitada,
    required String motivo,
    required String usuarioId,
  });

  /// Registra incidencia de caducidad
  ///
  /// [vehiculoId] ID del vehículo
  /// [titulo] Título de la incidencia
  /// [descripcion] Descripción detallada
  /// [reportadoPor] ID del usuario que reporta
  /// [reportadoPorNombre] Nombre del usuario en MAYÚSCULAS
  /// [empresaId] ID de la empresa
  Future<IncidenciaVehiculoEntity> registrarIncidencia({
    required String vehiculoId,
    required String titulo,
    required String descripcion,
    required String reportadoPor,
    required String reportadoPorNombre,
    required String empresaId,
  });

  /// Actualiza un item de stock
  ///
  /// [stock] Item de stock a actualizar
  Future<StockVehiculoEntity> actualizarItem({
    required StockVehiculoEntity stock,
  });

  /// Elimina un item de stock (establece cantidad en 0)
  ///
  /// [vehiculoId] ID del vehículo
  /// [productoId] ID del producto
  /// [usuarioId] ID del usuario que elimina
  /// [motivo] Motivo de eliminación
  Future<void> eliminarItem({
    required String vehiculoId,
    required String productoId,
    required String usuarioId,
    required String motivo,
  });

  /// Lotes de una línea de dotación (los que antes caducan primero)
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId);

  /// Corrige lote, caducidad o cantidad de un lote concreto
  Future<void> editarLote({
    required String loteId,
    String? lote,
    DateTime? fechaCaducidad,
    required int cantidad,
  });

  /// Solicitudes de reposición del usuario (más recientes primero)
  Future<List<SolicitudReposicionEntity>> getMisSolicitudes(String usuarioId);

  /// Anula una solicitud propia que siga pendiente
  Future<void> anularSolicitud(String solicitudId);

  /// Aviso en tiempo real cuando cambia el stock/caducidades del vehículo
  Stream<void> watchCambios(String vehiculoId);
}
