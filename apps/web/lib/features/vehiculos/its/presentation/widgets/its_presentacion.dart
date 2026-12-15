import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:material_ui/material_ui.dart';

/// Utilidades de presentación del módulo ITS (colores, textos y permisos)
class ItsPresentacion {
  const ItsPresentacion._();

  /// Roles que pueden registrar y editar ITS (borrar: solo admin)
  static const List<UserRole> rolesEscritura = <UserRole>[
    UserRole.admin,
    UserRole.jefeMantenimiento,
    UserRole.responsableFarmacia,
  ];

  /// El usuario (con cualquiera de sus roles) puede registrar/editar ITS
  static bool puedeEscribir() => getIt<RoleService>().tieneAlgunRol(rolesEscritura);

  /// El usuario es administrador (borra ITS y fuerza asignaciones)
  static bool esAdmin() => getIt<RoleService>().isAdminSync();

  static Color colorEstado(ItsEstado estado) {
    switch (estado) {
      case ItsEstado.vigente:
        return AppColors.success;
      case ItsEstado.proxima:
      case ItsEstado.critica:
        return AppColors.warning;
      case ItsEstado.caducada:
      case ItsEstado.desfavorable:
        return AppColors.error;
      case ItsEstado.sinIts:
        return AppColors.gray500;
    }
  }

  static Color colorResultado(ItsResultado? resultado) {
    switch (resultado) {
      case ItsResultado.favorable:
        return AppColors.success;
      case ItsResultado.favorableConDeficiencias:
        return AppColors.warning;
      case ItsResultado.desfavorable:
        return AppColors.error;
      case null:
        return AppColors.gray400;
    }
  }

  /// "Vence hoy", "En 12 días", "Vencida hace 3 días"
  static String dias(int? dias) {
    if (dias == null) {
      return GestionFormatters.vacio;
    }
    if (dias == 0) {
      return 'Vence hoy';
    }
    if (dias > 0) {
      return dias == 1 ? 'En 1 día' : 'En $dias días';
    }
    final int n = -dias;
    return n == 1 ? 'Vencida hace 1 día' : 'Vencida hace $n días';
  }

  /// Vehículo "matrícula · marca modelo"
  static String vehiculo(ItsEstadoVehiculoEntity e) =>
      e.marcaModelo.isEmpty ? e.matricula : '${e.matricula} · ${e.marcaModelo}';
}

/// Badge del estado de la ITS ajustado al ancho del texto
class ItsEstadoBadge extends StatelessWidget {
  const ItsEstadoBadge({required this.estado, super.key});

  final ItsEstado estado;

  @override
  Widget build(BuildContext context) {
    return ItsBadge(texto: estado.etiqueta, color: ItsPresentacion.colorEstado(estado));
  }
}

/// Badge genérico (texto y color) ajustado al ancho del texto
class ItsBadge extends StatelessWidget {
  const ItsBadge({required this.texto, required this.color, super.key});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ),
    );
  }
}
