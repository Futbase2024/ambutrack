import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sincroniza la cuenta de acceso (auth.users + `usuarios`) con la ficha de personal.
///
/// Todas las escrituras de cuentas pasan por la Edge Function `admin-users`
/// (vía [CuentasUsuarioDataSource]), que valida permisos en el servidor.
class AccesoPersonalService {
  AccesoPersonalService()
      : _usuarios = UsuarioDataSourceFactory.createSupabase(),
        _cuentas = CuentasUsuarioDataSourceFactory.createSupabase();

  final UsuarioDataSource _usuarios;
  final CuentasUsuarioDataSource _cuentas;

  SupabaseClient get _db => Supabase.instance.client;

  /// Roles que se pueden dar desde la ficha (los de gestión, desde Usuarios)
  static const Map<String, String> rolesAsignables = <String, String>{
    'conductor': 'Conductor',
    'sanitario': 'TES (Técnico en Emergencias Sanitarias)',
    'mecanico': 'Mecánico',
    'operador': 'Operador',
    'administrativo': 'Administrativo',
  };

  static const String rolPorDefecto = 'conductor';

  /// Crea o actualiza la cuenta de [persona] y la enlaza con la ficha.
  ///
  /// - Con cuenta enlazada: actualiza nombre, apellidos y DNI; si hay [clave], la cambia.
  /// - Sin cuenta: la crea solo si hay [clave] (con el email de la ficha y [rol]).
  ///
  /// - Con [actualizarEstado]: bloquea la cuenta si la ficha pasa a inactiva o la reactiva.
  ///
  /// Lanza [CuentaUsuarioException] con un mensaje apto para el usuario.
  Future<void> sincronizar({
    required PersonalEntity persona,
    String? clave,
    String rol = rolPorDefecto,
    bool actualizarEstado = false,
  }) async {
    final String? usuarioId = await _buscarCuenta(persona);
    final bool hayClave = clave != null && clave.isNotEmpty;

    if (usuarioId != null) {
      final UserEntity? actual = await _usuarios.getById(usuarioId);
      if (actual != null) {
        await _actualizar(actual, persona);
        if (hayClave) {
          await _cuentas.restablecerClave(usuarioId, clave);
        }
        if (actualizarEstado) {
          debugPrint('🔐 AccesoPersonal: ${persona.activo ? 'Reactivando' : 'Bloqueando'} cuenta $usuarioId');
          await _cuentas.cambiarEstado(usuarioId, activo: persona.activo);
        }
        await _enlazar(persona, usuarioId);
        return;
      }
    }

    if (!hayClave) {
      return;
    }
    final String nuevoId = await _cuentas.crear(_nuevaCuenta(persona, rol), clave);
    await _enlazar(persona, nuevoId);
  }

  /// Cuenta enlazada: `tpersonal.usuario_id` o, si falta, `usuarios.personal_id`
  Future<String?> _buscarCuenta(PersonalEntity persona) async {
    if (persona.usuarioId != null) {
      return persona.usuarioId;
    }
    final Map<String, dynamic>? fila =
        await _db.from('usuarios').select('id').eq('personal_id', persona.id).maybeSingle();
    return fila?['id'] as String?;
  }

  Future<void> _actualizar(UserEntity actual, PersonalEntity persona) async {
    debugPrint('🔐 AccesoPersonal: Actualizando cuenta ${actual.id}');
    await _cuentas.actualizar(
      actual.copyWith(
        metadata: <String, dynamic>{
          ...?actual.metadata,
          ..._perfil(persona),
        },
      ),
    );
  }

  UserEntity _nuevaCuenta(PersonalEntity persona, String rol) {
    final String email = (persona.email ?? '').trim().toLowerCase();
    if (email.isEmpty) {
      throw const CuentaUsuarioException('Para crear el acceso, la ficha necesita un email');
    }
    final DateTime ahora = DateTime.now();
    debugPrint('🔐 AccesoPersonal: Creando cuenta para la ficha ${persona.id}');
    return UserEntity(
      id: '',
      createdAt: ahora,
      updatedAt: ahora,
      email: email,
      roles: <String>[rol],
      phoneNumber: persona.movil ?? persona.telefono,
      metadata: _perfil(persona),
    );
  }

  Map<String, dynamic> _perfil(PersonalEntity persona) {
    return <String, dynamic>{
      'nombre': persona.nombre.toUpperCase(),
      'apellidos': persona.apellidos.toUpperCase(),
      'dni': persona.dni?.trim().toUpperCase(),
      'personalId': persona.id,
    };
  }

  Future<void> _enlazar(PersonalEntity persona, String usuarioId) async {
    if (persona.usuarioId == usuarioId) {
      return;
    }
    debugPrint('🔗 AccesoPersonal: Enlazando ficha ${persona.id} con cuenta $usuarioId');
    await _db.from('tpersonal').update(<String, dynamic>{'usuario_id': usuarioId}).eq('id', persona.id);
  }
}
