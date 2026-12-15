import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_elementos.dart';
import 'jp_formato.dart';

/// Fila de la plantilla: avatar con iniciales, nombre, categoría y estado de hoy
class JpPersonalFila extends StatelessWidget {
  const JpPersonalFila({super.key, required this.personal, required this.onTap});

  final PersonalEstadoEntity personal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PersonalEstadoEntity p = personal;
    final bool ausente = p.estado == EstadoPersonalHoy.ausente;
    return AppTarjeta(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: JpFila(
        inicio: JpAvatar(
          nombre: p.nombreCompleto,
          fondo: ausente ? AppColors.error.withValues(alpha: 0.15) : AppColors.primarySoft,
          colorTexto: ausente ? AppColors.onSurface : AppColors.primary,
        ),
        titulo: '${JpFormato.mayus(p.nombreCompleto)}${p.esPropio ? ' (TÚ)' : ''}',
        subtitulo: <String?>[p.categoria, p.base, p.detalle].whereType<String>().join(' · '),
        fin: JpChipPersonal(estado: p.estado),
      ),
    );
  }
}
