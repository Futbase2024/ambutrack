import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/checklist_resumen.dart';

/// Tarjeta destacada "Checklist de hoy" (Pre-Servicio diario)
///
/// - Pendiente: nº de elementos + "Empezar".
/// - Hecho: quién y a qué hora + "Ver checklist".
/// En ambos casos, "Otro checklist" abre el formulario para elegir otro tipo.
class ChecklistHoyCard extends StatelessWidget {
  const ChecklistHoyCard({
    super.key,
    required this.hecho,
    required this.elementos,
    required this.onEmpezar,
    required this.onVer,
  });

  final ChecklistVehiculoEntity? hecho;
  final int? elementos;
  final VoidCallback onEmpezar;
  final ValueChanged<String> onVer;

  @override
  Widget build(BuildContext context) {
    final ChecklistVehiculoEntity? c = hecho;
    final int? n = elementos;
    final String detalle = c != null
        ? '${c.realizadoPorNombre.toUpperCase()} · ${ChecklistResumen.hora(c.fechaRealizacion)}'
        : (n == null ? 'Pendiente de revisar hoy' : '$n elementos');

    return AppTarjeta(
      destacada: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Checklist de hoy', style: AppTextStyles.subtitle.copyWith(color: AppColors.primary)),
              ),
              AppBadgeEstado(
                estilo: c == null ? AppBadgeEstilo.aviso('Pendiente') : AppBadgeEstilo.ok('Hecho'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Checklist pre-servicio', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
          const SizedBox(height: 2),
          Text(
            detalle,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w400,
              color: AppColors.onSurfaceMuted,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 12),
          if (c == null)
            _BotonPrincipal(icono: Icons.play_arrow, texto: 'Empezar', onPressed: onEmpezar)
          else
            _BotonSecundario(icono: Icons.visibility_outlined, texto: 'Ver checklist', onPressed: () => onVer(c.id)),
          const SizedBox(height: 8),
          _BotonSecundario(icono: Icons.add, texto: 'Otro checklist', onPressed: onEmpezar),
        ],
      ),
    );
  }
}

class _BotonPrincipal extends StatelessWidget {
  const _BotonPrincipal({required this.icono, required this.texto, required this.onPressed});

  final IconData icono;
  final String texto;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 20),
      label: Text(texto),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        textStyle: AppTextStyles.subtitle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _BotonSecundario extends StatelessWidget {
  const _BotonSecundario({required this.icono, required this.texto, required this.onPressed});

  final IconData icono;
  final String texto;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 20),
      label: Text(texto),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.outline),
        minimumSize: const Size.fromHeight(48),
        textStyle: AppTextStyles.subtitle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
