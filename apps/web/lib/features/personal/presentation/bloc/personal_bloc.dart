import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart' show CuentaUsuarioException;
import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/features/personal/data/services/acceso_personal_service.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/personal_event.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/personal_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// BLoC para gestionar el estado de personal
///
/// ⚠️ PERMISOS CRUD:
/// - Admin: CRUD completo
/// - Jefe Personal: Create, Read, Update (NO Delete)
/// - Jefe Tráfico, Coordinador, Administrativo: Solo Read
/// - Conductor/Sanitario: Read/Update solo sus propios datos
/// - Operador: Solo Read
@injectable
class PersonalBloc extends Bloc<PersonalEvent, PersonalState> {
  PersonalBloc(this._personalRepository, this._roleService)
      : super(const PersonalInitial()) {
    on<PersonalLoadRequested>(_onLoadRequested);
    on<PersonalRefreshRequested>(_onRefreshRequested);
    on<PersonalCreateRequested>(_onCreateRequested);
    on<PersonalUpdateRequested>(_onUpdateRequested);
    on<PersonalDeleteRequested>(_onDeleteRequested);
  }

  final PersonalRepository _personalRepository;
  final RoleService _roleService;

  /// Cuenta de acceso ligada a la ficha (Edge Function `admin-users`)
  final AccesoPersonalService _acceso = AccesoPersonalService();

  static const String _rolPorDefecto = AccesoPersonalService.rolPorDefecto;

  Future<void> _onLoadRequested(
    PersonalLoadRequested event,
    Emitter<PersonalState> emit,
  ) async {
    final DateTime startTime = DateTime.now();
    debugPrint('👥 PersonalBloc: Iniciando carga de personal...');

    emit(const PersonalLoading());

    try {
      final List<PersonalEntity> personal = await _personalRepository.getAll();

      final Duration elapsed = DateTime.now().difference(startTime);
      debugPrint('⏱️ Tiempo de carga BLoC: ${elapsed.inMilliseconds}ms');

      emit(PersonalLoaded(
        personal: personal,
        total: personal.length,
        enServicio: 0,
        disponibles: 0,
        ausentes: 0,
      ));
    } on Exception catch (e) {
      emit(PersonalError(message: e.toString()));
    }
  }

  Future<void> _onRefreshRequested(
    PersonalRefreshRequested event,
    Emitter<PersonalState> emit,
  ) async {
    try {
      final List<PersonalEntity> personal = await _personalRepository.getAll();

      emit(PersonalLoaded(
        personal: personal,
        total: personal.length,
        enServicio: 0,
        disponibles: 0,
        ausentes: 0,
      ));
    } on Exception catch (e) {
      emit(PersonalError(message: e.toString()));
    }
  }

  Future<void> _onCreateRequested(
    PersonalCreateRequested event,
    Emitter<PersonalState> emit,
  ) async {
    try {
      // ✅ VALIDAR PERMISOS: Solo Admin y Jefe Personal pueden crear
      if (!await _roleService.canCreate(AppModule.personal)) {
        debugPrint('🚫 PersonalBloc: Usuario sin permisos para crear personal');
        emit(const PersonalError(
          message: 'No tienes permisos para crear personal.\n'
              'Solo usuarios con rol Administrador o Jefe de Personal pueden crear.',
        ));
        return;
      }

      debugPrint('👥 PersonalBloc: Creando personal...');
      final PersonalEntity creado = await _personalRepository.create(event.persona);

      try {
        await _acceso.sincronizar(persona: creado, clave: event.clave, rol: event.rolAcceso ?? _rolPorDefecto);
      } on Exception catch (e) {
        // Rollback: sin acceso válido no dejamos la ficha a medias (se podría duplicar al reintentar)
        debugPrint('❌ PersonalBloc: Falló el acceso, deshaciendo alta de ${creado.id} - $e');
        await _personalRepository.delete(creado.id);
        emit(PersonalError(message: 'No se ha creado la ficha porque falló el acceso:\n${_mensaje(e)}'));
        return;
      }

      await _emitirLista(emit);
      debugPrint('✅ PersonalBloc: Personal creado');
    } on Exception catch (e) {
      debugPrint('❌ PersonalBloc: Error al crear personal - $e');
      emit(PersonalError(message: e.toString()));
    }
  }

  Future<void> _onUpdateRequested(
    PersonalUpdateRequested event,
    Emitter<PersonalState> emit,
  ) async {
    try {
      // ✅ VALIDAR PERMISOS: Admin, Jefe Personal, Conductor/Sanitario (sus datos)
      if (!await _roleService.canUpdate(AppModule.personal)) {
        debugPrint('🚫 PersonalBloc: Usuario sin permisos para actualizar personal');
        emit(const PersonalError(
          message: 'No tienes permisos para actualizar personal.\n'
              'Solo usuarios autorizados pueden editar datos de personal.',
        ));
        return;
      }

      debugPrint('👥 PersonalBloc: Actualizando personal ${event.persona.id}...');
      await _personalRepository.update(event.persona);

      try {
        await _acceso.sincronizar(
          persona: event.persona,
          clave: event.clave,
          rol: event.rolAcceso ?? _rolPorDefecto,
          actualizarEstado: event.estadoCambiado,
        );
      } on Exception catch (e) {
        debugPrint('❌ PersonalBloc: Ficha guardada pero falló el acceso - $e');
        emit(PersonalError(message: 'La ficha se ha guardado, pero no se pudo actualizar el acceso:\n${_mensaje(e)}'));
        return;
      }

      await _emitirLista(emit);
      debugPrint('✅ PersonalBloc: Personal actualizado');
    } on Exception catch (e) {
      debugPrint('❌ PersonalBloc: Error al actualizar personal - $e');
      emit(PersonalError(message: e.toString()));
    }
  }

  Future<void> _emitirLista(Emitter<PersonalState> emit) async {
    final List<PersonalEntity> personal = await _personalRepository.getAll();
    emit(PersonalLoaded(
      personal: personal,
      total: personal.length,
      enServicio: 0,
      disponibles: 0,
      ausentes: 0,
    ));
  }

  static String _mensaje(Exception e) => e is CuentaUsuarioException ? e.message : e.toString();

  Future<void> _onDeleteRequested(
    PersonalDeleteRequested event,
    Emitter<PersonalState> emit,
  ) async {
    // NO emitir PersonalLoading para evitar que se desmonte el widget
    // El loading se maneja en la UI con un diálogo

    try {
      // ✅ VALIDAR PERMISOS: Solo Admin puede eliminar personal
      if (!await _roleService.canDelete(AppModule.personal)) {
        debugPrint('🚫 PersonalBloc: Usuario sin permisos para eliminar personal');
        emit(const PersonalError(
          message: 'No tienes permisos para eliminar personal.\n'
              'Solo usuarios con rol Administrador pueden eliminar personal.',
        ));
        return;
      }

      final DateTime startTime = DateTime.now();
      debugPrint('⏱️ PersonalBloc: Iniciando eliminación de personal...');

      final DateTime t1 = DateTime.now();
      await _personalRepository.delete(event.id);
      debugPrint('⏱️ PersonalBloc: Delete completado en ${DateTime.now().difference(t1).inMilliseconds}ms');

      final DateTime t2 = DateTime.now();
      final List<PersonalEntity> personal = await _personalRepository.getAll();
      debugPrint('⏱️ PersonalBloc: GetAll completado en ${DateTime.now().difference(t2).inMilliseconds}ms');

      emit(PersonalLoaded(
        personal: personal,
        total: personal.length,
        enServicio: 0,
        disponibles: 0,
        ausentes: 0,
      ));

      final Duration totalTime = DateTime.now().difference(startTime);
      debugPrint('⏱️ PersonalBloc: ✅ TOTAL eliminación: ${totalTime.inMilliseconds}ms');
    } on Exception catch (e) {
      debugPrint('❌ PersonalBloc: Error al eliminar personal - $e');
      emit(PersonalError(message: e.toString()));
    }
  }
}
