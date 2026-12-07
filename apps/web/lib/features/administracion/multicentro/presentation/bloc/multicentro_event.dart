import 'dart:typed_data';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Eventos del MulticentroBloc
abstract class MulticentroEvent extends Equatable {
  const MulticentroEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Carga (o recarga) empresas y usuarios
class MulticentroLoadRequested extends MulticentroEvent {
  const MulticentroLoadRequested();
}

/// Guarda los datos para documentos de una empresa y, opcionalmente, su logo
class MulticentroEmpresaGuardarRequested extends MulticentroEvent {
  const MulticentroEmpresaGuardarRequested({
    required this.empresa,
    this.logoBytes,
    this.logoExtension,
    this.quitarLogo = false,
  });

  /// Empresa con los datos ya editados
  final EmpresaTenantEntity empresa;

  /// Nuevo logo (si se ha seleccionado uno)
  final Uint8List? logoBytes;
  final String? logoExtension;

  /// Eliminar el logo actual
  final bool quitarLogo;

  @override
  List<Object?> get props => <Object?>[empresa, logoBytes?.length, logoExtension, quitarLogo];
}

/// Alta de una empresa nueva vía RPC `fn_alta_empresa` (solo superadmin)
class MulticentroEmpresaAltaRequested extends MulticentroEvent {
  const MulticentroEmpresaAltaRequested({
    required this.nombre,
    this.cif,
    this.email,
    this.telefono,
    this.direccion,
  });

  final String nombre;
  final String? cif;
  final String? email;
  final String? telefono;
  final String? direccion;

  @override
  List<Object?> get props => <Object?>[nombre, cif, email, telefono, direccion];
}
