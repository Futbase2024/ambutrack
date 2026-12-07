import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Estados del MulticentroBloc
abstract class MulticentroState extends Equatable {
  const MulticentroState();

  @override
  List<Object?> get props => <Object?>[];
}

class MulticentroInitial extends MulticentroState {
  const MulticentroInitial();
}

class MulticentroLoading extends MulticentroState {
  const MulticentroLoading();
}

/// Empresas cargadas junto con los usuarios (para contar usuarios por empresa)
class MulticentroLoaded extends MulticentroState {
  const MulticentroLoaded({required this.empresas, required this.usuarios, this.esSuperadmin = false});

  final List<EmpresaTenantEntity> empresas;
  final List<UserEntity> usuarios;

  /// El usuario es superadmin de plataforma (puede dar de alta empresas)
  final bool esSuperadmin;

  /// Usuarios asignados a la empresa [empresaId]
  List<UserEntity> usuariosDe(String empresaId) =>
      usuarios.where((UserEntity u) => u.empresaId == empresaId).toList();

  /// Usuarios sin empresa asignada
  int get usuariosSinEmpresa => usuarios.where((UserEntity u) => u.empresaId == null).length;

  @override
  List<Object?> get props => <Object?>[empresas, usuarios, esSuperadmin];
}

class MulticentroError extends MulticentroState {
  const MulticentroError({required this.message});

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Estado transitorio: empresa guardada (lo escucha el formulario)
class MulticentroEmpresaGuardada extends MulticentroState {
  const MulticentroEmpresaGuardada(this.empresa);

  final EmpresaTenantEntity empresa;

  @override
  List<Object?> get props => <Object?>[empresa];
}

/// Estado transitorio: error al guardar (lo escucha el formulario)
class MulticentroGuardarError extends MulticentroState {
  const MulticentroGuardarError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Estado transitorio: empresa dada de alta (lo escucha el formulario de alta)
class MulticentroEmpresaCreada extends MulticentroState {
  const MulticentroEmpresaCreada({required this.empresaId, required this.nombre});

  final String empresaId;
  final String nombre;

  @override
  List<Object?> get props => <Object?>[empresaId, nombre];
}
