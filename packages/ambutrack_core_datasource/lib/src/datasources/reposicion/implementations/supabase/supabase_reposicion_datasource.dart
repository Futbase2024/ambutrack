import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/botella_oxigeno_entity.dart';
import '../../entities/lote_vehiculo_entity.dart';
import '../../entities/pedido_reposicion_entity.dart';
import '../../entities/solicitud_reposicion_entity.dart';
import '../../models/reposicion_supabase_models.dart';
import '../../reposicion_contract.dart';
import 'supabase_control_material.dart';

/// Implementación Supabase de reposición (tabla `stock_vehiculo_lotes`, `solicitudes_reposicion` y RPC `fn_*`)
class SupabaseReposicionDataSource with SupabaseControlMaterial implements ReposicionDataSource {
  SupabaseReposicionDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  @override
  SupabaseClient get clienteMaterial => _supabase;

  static String? _dia(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String? _limpio(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) async {
    try {
      debugPrint('📦 ReposicionDataSource: $fn');
      return await _supabase.rpc<dynamic>(fn, params: params);
    } on PostgrestException catch (e) {
      debugPrint('❌ ReposicionDataSource.$fn: ${e.message}');
      throw ReposicionException(e.message, requiereMotivoFefo: e.hint == 'FEFO');
    }
  }

  // ---------------------------------------------------------------- Lotes

  @override
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId) async {
    final List<Map<String, dynamic>> filas = await _supabase
        .from('stock_vehiculo_lotes')
        .select(LoteVehiculoSupabaseModel.select)
        .eq('stock_vehiculo_id', stockVehiculoId)
        .order('fecha_caducidad', ascending: true, nullsFirst: false);
    return filas.map((Map<String, dynamic> j) => LoteVehiculoSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<List<LoteVehiculoEntity>> getLotesVehiculo(String vehiculoId) async {
    final List<Map<String, dynamic>> filas = await _supabase
        .from('stock_vehiculo_lotes')
        .select('${LoteVehiculoSupabaseModel.select}, stock_vehiculo!inner(vehiculo_id)')
        .eq('stock_vehiculo.vehiculo_id', vehiculoId)
        .gt('cantidad', 0)
        .order('fecha_caducidad', ascending: true, nullsFirst: false);
    return filas.map((Map<String, dynamic> j) => LoteVehiculoSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId) async {
    final List<Map<String, dynamic>> filas = await _supabase
        .from('stock')
        .select(LoteAlmacenSupabaseModel.select)
        .eq('id_producto', productoId)
        .eq('activo', true)
        .gt('cantidad_actual', 0)
        .order('fecha_caducidad', ascending: true, nullsFirst: false)
        .order('created_at', ascending: true);
    final List<LoteAlmacenEntity> lotes = <LoteAlmacenEntity>[];
    bool fefoAsignado = false;
    for (final Map<String, dynamic> j in filas) {
      final LoteAlmacenEntity provisional = LoteAlmacenSupabaseModel(j, esFefo: false).toEntity();
      if (provisional.disponible <= 0) {
        continue;
      }
      final bool esFefo = !fefoAsignado && !provisional.caducado;
      fefoAsignado = fefoAsignado || esFefo;
      lotes.add(LoteAlmacenSupabaseModel(j, esFefo: esFefo).toEntity());
    }
    return lotes;
  }

  @override
  Future<void> transferirLote({
    required String stockId,
    required String vehiculoId,
    required int cantidad,
    String? motivo,
    String? motivoNoFefo,
  }) async {
    await _rpc('fn_transferir_lote_a_vehiculo', <String, dynamic>{
      'p_stock_id': stockId,
      'p_vehiculo_id': vehiculoId,
      'p_cantidad': cantidad,
      'p_motivo': _limpio(motivo),
      'p_motivo_no_fefo': _limpio(motivoNoFefo),
    });
  }

  @override
  Future<void> reponerLote({required String loteId, required String stockId, int? cantidad, String? motivoNoFefo}) async {
    await _rpc('fn_reponer_lote', <String, dynamic>{
      'p_lote_id': loteId,
      'p_stock_id': stockId,
      'p_cantidad': cantidad,
      'p_motivo_no_fefo': _limpio(motivoNoFefo),
    });
  }

  @override
  Future<void> devolverAAlmacen({
    required String loteId,
    required String almacenId,
    int? cantidad,
    String? motivo,
  }) async {
    await _rpc('fn_devolver_a_almacen', <String, dynamic>{
      'p_lote_id': loteId,
      'p_almacen_id': almacenId,
      'p_cantidad': cantidad,
      'p_motivo': _limpio(motivo),
    });
  }

  @override
  Future<void> transferirEntreVehiculos({
    required String loteId,
    required String vehiculoDestinoId,
    int? cantidad,
    String? motivo,
  }) async {
    await _rpc('fn_transferir_entre_vehiculos', <String, dynamic>{
      'p_lote_id': loteId,
      'p_vehiculo_destino_id': vehiculoDestinoId,
      'p_cantidad': cantidad,
      'p_motivo': _limpio(motivo),
    });
  }

  @override
  Future<void> bajaLote({required String loteId, int? cantidad, String? motivo}) async {
    await _rpc('fn_baja_lote_vehiculo', <String, dynamic>{
      'p_lote_id': loteId,
      'p_cantidad': cantidad,
      'p_motivo': _limpio(motivo),
    });
  }

  @override
  Future<Map<String, dynamic>> registrarLote({
    required String vehiculoId,
    required String productoId,
    required int cantidad,
    String? lote,
    DateTime? fechaCaducidad,
    String? motivo,
  }) async {
    final dynamic r = await _rpc('fn_registrar_lote_vehiculo', <String, dynamic>{
      'p_vehiculo_id': vehiculoId,
      'p_producto_id': productoId,
      'p_cantidad': cantidad,
      'p_lote': _limpio(lote),
      'p_fecha_caducidad': _dia(fechaCaducidad),
      'p_motivo': _limpio(motivo),
    });
    return r is Map<String, dynamic> ? r : <String, dynamic>{'success': true};
  }

  @override
  Future<void> editarLote({
    required String loteId,
    String? lote,
    DateTime? fechaCaducidad,
    required int cantidad,
  }) async {
    await _rpc('fn_editar_lote_vehiculo', <String, dynamic>{
      'p_lote_id': loteId,
      'p_lote': _limpio(lote),
      'p_fecha_caducidad': _dia(fechaCaducidad),
      'p_cantidad': cantidad,
    });
  }

  // ---------------------------------------------------------- Solicitudes

  @override
  Future<String> solicitar({
    required String vehiculoId,
    required String productoId,
    required int cantidad,
    required CausaReposicion causa,
    String? observaciones,
    String? loteVehiculoId,
  }) async {
    final dynamic id = await _rpc('fn_solicitar_reposicion', <String, dynamic>{
      'p_vehiculo_id': vehiculoId,
      'p_producto_id': productoId,
      'p_cantidad': cantidad,
      'p_causa': causa.valor,
      'p_observaciones': _limpio(observaciones),
      'p_lote_vehiculo_id': loteVehiculoId,
    });
    return id?.toString() ?? '';
  }

  @override
  Future<List<SolicitudReposicionEntity>> getSolicitudes({
    EstadoSolicitudReposicion? estado,
    String? solicitadoPor,
    int limite = 100,
  }) async {
    PostgrestFilterBuilder<List<Map<String, dynamic>>> q = _supabase
        .from('solicitudes_reposicion')
        .select(SolicitudReposicionSupabaseModel.select);
    if (estado != null) {
      q = q.eq('estado', estado.valor);
    }
    if (solicitadoPor != null) {
      q = q.eq('solicitado_por', solicitadoPor);
    }
    final List<Map<String, dynamic>> filas = await q.order('created_at', ascending: false).limit(limite);
    final List<SolicitudReposicionEntity> lista = filas
        .map((Map<String, dynamic> j) => SolicitudReposicionSupabaseModel.fromJson(j).toEntity())
        .toList();
    final Map<String, String> nombres = await _nombres(
      lista.map((SolicitudReposicionEntity s) => s.solicitadoPor).toSet(),
    );
    return lista.map((SolicitudReposicionEntity s) => s.conSolicitante(nombres[s.solicitadoPor])).toList();
  }

  /// Nombres en MAYÚSCULAS de los solicitantes (si RLS no deja leerlos, se omiten)
  Future<Map<String, String>> _nombres(Set<String> ids) async {
    if (ids.isEmpty) {
      return const <String, String>{};
    }
    try {
      final List<Map<String, dynamic>> filas = await _supabase
          .from('usuarios')
          .select('id, nombre, apellidos')
          .inFilter('id', ids.toList());
      return <String, String>{
        for (final Map<String, dynamic> u in filas)
          u['id'].toString(): '${u['nombre'] ?? ''} ${u['apellidos'] ?? ''}'.trim().toUpperCase(),
      };
    } catch (e) {
      debugPrint('⚠️ ReposicionDataSource: sin nombres de solicitantes: $e');
      return const <String, String>{};
    }
  }

  @override
  Future<void> servir({
    required String solicitudId,
    required String stockId,
    int? cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) async {
    await _rpc('fn_servir_reposicion', <String, dynamic>{
      'p_id': solicitudId,
      'p_stock_id': stockId,
      'p_cantidad': cantidad,
      'p_motivo_no_fefo': _limpio(motivoNoFefo),
      'p_retirar_caducado': retirarCaducado,
    });
  }

  @override
  Future<void> preparar({
    required String solicitudId,
    required String stockId,
    int? cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) async {
    await _rpc('fn_preparar_reposicion', <String, dynamic>{
      'p_id': solicitudId,
      'p_stock_id': stockId,
      'p_cantidad': cantidad,
      'p_motivo_no_fefo': _limpio(motivoNoFefo),
      'p_retirar_caducado': retirarCaducado,
    });
  }

  @override
  Future<void> entregar(String solicitudId) async {
    await _rpc('fn_entregar_reposicion', <String, dynamic>{'p_id': solicitudId});
  }

  @override
  Future<void> cambiarBotella({
    required String stockVehiculoId,
    required int posicion,
    required String stockId,
    String? motivoNoFefo,
  }) async {
    await _rpc('fn_cambiar_botella_oxigeno', <String, dynamic>{
      'p_stock_vehiculo_id': stockVehiculoId,
      'p_posicion': posicion,
      'p_stock_id': stockId,
      'p_motivo_no_fefo': _limpio(motivoNoFefo),
    });
  }

  @override
  Future<void> bajaStockAlmacen({required String stockId, int? cantidad, String? motivo}) async {
    await _rpc('fn_baja_stock_almacen', <String, dynamic>{
      'p_stock_id': stockId,
      'p_cantidad': cantidad,
      'p_motivo': _limpio(motivo),
    });
  }

  @override
  Future<void> rechazar({required String solicitudId, required String motivo}) async {
    await _rpc('fn_rechazar_reposicion', <String, dynamic>{'p_id': solicitudId, 'p_motivo': motivo.trim()});
  }

  @override
  Future<void> anular(String solicitudId) async {
    await _rpc('fn_anular_reposicion', <String, dynamic>{'p_id': solicitudId});
  }

  @override
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota}) async {
    await _rpc('fn_atender_reposicion_sin_almacen', <String, dynamic>{'p_id': solicitudId, 'p_nota': nota.trim()});
  }

  // --------------------------------------------------------------- Pedidos

  @override
  Future<ResultadoPedidoReposicion> solicitarPedido({
    required String vehiculoId,
    required List<LineaPedidoReposicion> lineas,
    String? observaciones,
  }) async {
    final dynamic r = await _rpc('fn_solicitar_reposicion_pedido', <String, dynamic>{
      'p_vehiculo_id': vehiculoId,
      'p_lineas': lineas.map((LineaPedidoReposicion l) => l.toJson()).toList(),
      'p_observaciones': _limpio(observaciones),
    });
    return ResultadoPedidoSupabaseModel(_mapa(r)).toEntity();
  }

  @override
  Future<List<ProductoCatalogoEntity>> getCatalogoProductos() async {
    final List<Map<String, dynamic>> filas = await _supabase
        .from('productos')
        .select(ProductoCatalogoSupabaseModel.select)
        .eq('activo', true)
        .order('nombre');
    return filas.map((Map<String, dynamic> j) => ProductoCatalogoSupabaseModel(j).toEntity()).toList();
  }

  // --------------------------------------------------------------- Oxígeno

  @override
  Future<List<BotellaOxigenoEntity>> getEstadoOxigeno(String vehiculoId) async {
    final dynamic r = await _rpc('fn_estado_oxigeno', <String, dynamic>{'p_vehiculo_id': vehiculoId});
    if (r is! List) {
      return const <BotellaOxigenoEntity>[];
    }
    return r
        .whereType<Map<String, dynamic>>()
        .map((Map<String, dynamic> j) => BotellaOxigenoSupabaseModel(j).toEntity())
        .toList();
  }

  @override
  Future<List<BotellaOxigenoEntity>> getEstadoOxigenoFlota() async {
    final dynamic r = await _rpc('fn_estado_oxigeno_flota', const <String, dynamic>{});
    if (r is! List) {
      return const <BotellaOxigenoEntity>[];
    }
    return r
        .whereType<Map<String, dynamic>>()
        .map((Map<String, dynamic> j) => BotellaOxigenoSupabaseModel(j).toEntity())
        .toList();
  }

  @override
  Future<ResultadoLecturasOxigeno> registrarOxigeno({
    required String vehiculoId,
    required List<LecturaOxigeno> lecturas,
  }) async {
    final dynamic r = await _rpc('fn_registrar_oxigeno', <String, dynamic>{
      'p_vehiculo_id': vehiculoId,
      'p_lecturas': lecturas.map((LecturaOxigeno l) => l.toJson()).toList(),
    });
    return ResultadoLecturasOxigenoSupabaseModel(_mapa(r)).toEntity();
  }

  static Map<String, dynamic> _mapa(Object? v) => v is Map<String, dynamic> ? v : const <String, dynamic>{};
}
