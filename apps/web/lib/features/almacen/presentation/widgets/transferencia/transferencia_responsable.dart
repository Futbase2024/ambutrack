import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/producto/producto_bloc.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/producto/producto_state.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Nombre (en mayúsculas) del usuario autenticado que entrega el material
String transferenciaResponsable(BuildContext context) {
  final AuthState s = context.read<AuthBloc>().state;
  if (s is! AuthAuthenticated) {
    return '—';
  }
  final String nombre = (s.user.displayName ?? '').trim();
  return (nombre.isEmpty ? s.user.email : nombre).toUpperCase();
}

/// CN formateado por id de producto (solo los que lo tienen), para el albarán
Map<String, String> transferenciaCnPorProducto(BuildContext context) {
  final ProductoState p = context.read<ProductoBloc>().state;
  if (p is! ProductoLoaded) {
    return const <String, String>{};
  }
  return <String, String>{
    for (final ProductoEntity e in p.productos)
      if (e.codigoNacionalFormateado != null) e.id: e.codigoNacionalFormateado!,
  };
}
