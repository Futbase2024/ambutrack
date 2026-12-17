import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';

class JmVehiculoDetalleState extends Equatable {
  const JmVehiculoDetalleState({
    this.carga = CargaJefatura.cargando,
    this.vehiculo,
    this.incidencias = const <IncidenciaVehiculoEntity>[],
    this.alertas = const <AlertaMantenimientoEntity>[],
    this.checklist,
    this.dotacion = const <StockVehiculoEntity>[],
    this.mantenimientos = const <MantenimientoEntity>[],
    this.documentos = const <DocumentacionVehiculoEntity>[],
    this.itv = const <ItvRevisionEntity>[],
    this.error,
  });

  final CargaJefatura carga;
  final VehiculoEntity? vehiculo;
  final List<IncidenciaVehiculoEntity> incidencias;

  /// Alertas abiertas del vehículo (ITV, seguro, revisiones...), más urgentes primero
  final List<AlertaMantenimientoEntity> alertas;

  /// Último checklist (de cualquier tipo)
  final ChecklistVehiculoEntity? checklist;

  /// Dotación del vehículo (equipamiento y documentos)
  final List<StockVehiculoEntity> dotacion;

  /// Mantenimientos completados, más recientes primero
  final List<MantenimientoEntity> mantenimientos;

  /// Documentos del vehículo (seguros, permisos...), por fecha de vencimiento
  final List<DocumentacionVehiculoEntity> documentos;

  /// ITV y revisiones, más recientes primero
  final List<ItvRevisionEntity> itv;
  final String? error;

  JmVehiculoDetalleState conExtras({
    ChecklistVehiculoEntity? checklist,
    List<StockVehiculoEntity>? dotacion,
    List<MantenimientoEntity>? mantenimientos,
    List<DocumentacionVehiculoEntity>? documentos,
    List<ItvRevisionEntity>? itv,
  }) {
    return JmVehiculoDetalleState(
      carga: carga,
      vehiculo: vehiculo,
      incidencias: incidencias,
      alertas: alertas,
      checklist: checklist ?? this.checklist,
      dotacion: dotacion ?? this.dotacion,
      mantenimientos: mantenimientos ?? this.mantenimientos,
      documentos: documentos ?? this.documentos,
      itv: itv ?? this.itv,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    carga,
    vehiculo,
    incidencias,
    alertas,
    checklist,
    dotacion,
    mantenimientos,
    documentos,
    itv,
    error,
  ];
}

/// Ficha de un vehículo: datos, vencimientos e incidencias
class JmVehiculoDetalleCubit extends Cubit<JmVehiculoDetalleState> {
  JmVehiculoDetalleCubit(this._flota, this._incidencias) : super(const JmVehiculoDetalleState());

  final JmFlotaRepository _flota;
  final JmIncidenciasRepository _incidencias;

  Future<void> cargar(String id) async {
    try {
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _flota.getVehiculo(id),
        _incidencias.getByVehiculoId(id),
        _flota.getAlertas(),
      ]);
      final VehiculoEntity? vehiculo = r[0] as VehiculoEntity?;
      if (vehiculo == null) {
        emit(const JmVehiculoDetalleState(carga: CargaJefatura.error, error: 'El vehículo no existe.'));
        return;
      }
      final List<AlertaMantenimientoEntity> alertas =
          (r[2]! as List<AlertaMantenimientoEntity>)
              .where((AlertaMantenimientoEntity a) => a.abierta && a.vehiculoId == id)
              .toList()
            ..sort((AlertaMantenimientoEntity a, AlertaMantenimientoEntity b) => a.urgencia.compareTo(b.urgencia));
      emit(
        JmVehiculoDetalleState(
          carga: CargaJefatura.listo,
          vehiculo: vehiculo,
          incidencias: r[1]! as List<IncidenciaVehiculoEntity>,
          alertas: alertas,
        ),
      );
      await _cargarExtras(id);
    } catch (e) {
      debugPrint('❌ [JmVehiculoDetalleCubit] Error al cargar $id: $e');
      emit(const JmVehiculoDetalleState(carga: CargaJefatura.error, error: 'No se ha podido cargar el vehículo.'));
    }
  }

  /// URL que se puede abrir de un documento adjunto
  Future<String> urlDocumento(String url) => _flota.urlDocumento(url);

  /// Checklist, dotación, documentos e historiales: informativos, si alguno falla la ficha sigue siendo usable
  Future<void> _cargarExtras(String id) async {
    final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
      _seguro<ChecklistVehiculoEntity?>(() => _flota.getUltimoChecklist(id), 'checklist'),
      _seguro<List<StockVehiculoEntity>>(() => _flota.getDotacion(id), 'dotación'),
      _seguro<List<MantenimientoEntity>>(() => _flota.getMantenimientos(id), 'mantenimientos'),
      _seguro<List<DocumentacionVehiculoEntity>>(() => _flota.getDocumentos(id), 'documentación'),
      _seguro<List<ItvRevisionEntity>>(() => _flota.getItvRevisiones(id), 'ITV'),
    ]);
    final List<ItvRevisionEntity>? itv = r[4] as List<ItvRevisionEntity>?;
    final List<MantenimientoEntity>? mant = r[2] as List<MantenimientoEntity>?;
    emit(
      state.conExtras(
        checklist: r[0] as ChecklistVehiculoEntity?,
        dotacion: r[1] as List<StockVehiculoEntity>?,
        mantenimientos: mant == null
            ? null
            : (mant.where((MantenimientoEntity m) => m.estado == EstadoMantenimiento.completado).toList()
                ..sort((MantenimientoEntity a, MantenimientoEntity b) => b.fecha.compareTo(a.fecha))),
        documentos: r[3] as List<DocumentacionVehiculoEntity>?,
        itv: itv == null
            ? null
            : (List<ItvRevisionEntity>.of(itv)
                ..sort((ItvRevisionEntity a, ItvRevisionEntity b) => b.fecha.compareTo(a.fecha))),
      ),
    );
  }

  Future<T?> _seguro<T>(Future<T> Function() carga, String que) async {
    try {
      return await carga();
    } catch (e) {
      debugPrint('⚠️ [JmVehiculoDetalleCubit] Sin $que: $e');
      return null;
    }
  }
}
