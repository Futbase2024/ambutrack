import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/permissions/crud_permissions.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/cupos_ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resultado de la última escritura
enum CupoOperacion { ninguna, guardando, guardado, restablecido, error }

/// Estado de la pestaña "Días anuales" de un empleado
class CuposAusenciaState extends Equatable {
  const CuposAusenciaState({
    required this.anio,
    this.cargando = true,
    this.saldos = const <SaldoAusenciaEntity>[],
    this.tipos = const <TipoAusenciaEntity>[],
    this.puedeEditar = false,
    this.operacion = CupoOperacion.ninguna,
    this.error,
  });

  final int anio;
  final bool cargando;

  /// Motivos con cupo (por defecto de empresa o ajuste del trabajador)
  final List<SaldoAusenciaEntity> saldos;

  /// Todos los motivos activos (para añadir un ajuste a uno sin cupo)
  final List<TipoAusenciaEntity> tipos;

  /// Solo admin y jefe de personal (lo mismo que exige la RLS)
  final bool puedeEditar;
  final CupoOperacion operacion;
  final String? error;

  /// Motivos sin cupo todavía para este trabajador y año
  List<TipoAusenciaEntity> get tiposSinCupo => tipos
      .where((TipoAusenciaEntity t) => !saldos.any((SaldoAusenciaEntity s) => s.idTipoAusencia == t.id))
      .toList();

  CuposAusenciaState copyWith({
    int? anio,
    bool? cargando,
    List<SaldoAusenciaEntity>? saldos,
    List<TipoAusenciaEntity>? tipos,
    bool? puedeEditar,
    CupoOperacion? operacion,
    String? error,
  }) {
    return CuposAusenciaState(
      anio: anio ?? this.anio,
      cargando: cargando ?? this.cargando,
      saldos: saldos ?? this.saldos,
      tipos: tipos ?? this.tipos,
      puedeEditar: puedeEditar ?? this.puedeEditar,
      operacion: operacion ?? this.operacion,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[anio, cargando, saldos, tipos, puedeEditar, operacion, error];
}

/// Carga el saldo por motivo de un empleado y gestiona sus ajustes por año
class CuposAusenciaCubit extends Cubit<CuposAusenciaState> {
  CuposAusenciaCubit(this._cupos, this._tipos, this._roleService, this.personalId)
      : super(CuposAusenciaState(anio: DateTime.now().year));

  final CuposAusenciaRepository _cupos;
  final TipoAusenciaRepository _tipos;
  final RoleService _roleService;
  final String personalId;

  Future<void> iniciar() async {
    try {
      final UserRole rol = await _roleService.getCurrentUserRole();
      final List<TipoAusenciaEntity> tipos = await _tipos.getAll();
      emit(state.copyWith(tipos: tipos, puedeEditar: CrudPermissions.canUpdate(rol, AppModule.personal)));
    } catch (e) {
      debugPrint('❌ CuposAusenciaCubit: error al iniciar: $e');
    }
    await cargar(state.anio);
  }

  Future<void> cargar(int anio) async {
    emit(state.copyWith(anio: anio, cargando: true));
    try {
      final List<SaldoAusenciaEntity> saldos = await _cupos.getSaldos(personalId: personalId, anio: anio);
      emit(state.copyWith(cargando: false, saldos: saldos));
    } catch (e) {
      debugPrint('❌ CuposAusenciaCubit: error al cargar: $e');
      emit(state.copyWith(cargando: false, saldos: const <SaldoAusenciaEntity>[], error: 'No se pudo cargar: $e'));
    }
  }

  Future<void> guardar({required String idTipoAusencia, required int dias}) async {
    emit(state.copyWith(operacion: CupoOperacion.guardando));
    try {
      await _cupos.guardarCupo(CupoAusenciaPersonalEntity(
        idPersonal: personalId,
        idTipoAusencia: idTipoAusencia,
        anio: state.anio,
        dias: dias,
      ));
      final List<SaldoAusenciaEntity> saldos = await _cupos.getSaldos(personalId: personalId, anio: state.anio);
      emit(state.copyWith(saldos: saldos, operacion: CupoOperacion.guardado));
    } catch (e) {
      debugPrint('❌ CuposAusenciaCubit: error al guardar: $e');
      emit(state.copyWith(operacion: CupoOperacion.error, error: '$e'));
    }
  }

  Future<void> restablecer(String idTipoAusencia) async {
    emit(state.copyWith(operacion: CupoOperacion.guardando));
    try {
      await _cupos.eliminarCupo(personalId: personalId, idTipoAusencia: idTipoAusencia, anio: state.anio);
      final List<SaldoAusenciaEntity> saldos = await _cupos.getSaldos(personalId: personalId, anio: state.anio);
      emit(state.copyWith(saldos: saldos, operacion: CupoOperacion.restablecido));
    } catch (e) {
      debugPrint('❌ CuposAusenciaCubit: error al restablecer: $e');
      emit(state.copyWith(operacion: CupoOperacion.error, error: '$e'));
    }
  }
}
