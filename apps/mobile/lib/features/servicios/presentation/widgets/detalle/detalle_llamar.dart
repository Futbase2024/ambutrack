import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'detalle_acciones_externas.dart';

/// Botón secundario "Llamar" al paciente
///
/// Con un teléfono llama directamente; con móvil y fijo deja elegir.
/// Deshabilitado si el paciente no tiene teléfono.
class DetalleBotonLlamar extends StatelessWidget {
  const DetalleBotonLlamar({super.key, this.paciente});

  final PacienteEntity? paciente;

  static bool _tiene(String? v) => v != null && v.trim().isNotEmpty;

  List<_Telefono> get _telefonos => <_Telefono>[
        if (_tiene(paciente?.telefonoMovil)) _Telefono('Móvil', paciente!.telefonoMovil!, Icons.phone_android),
        if (_tiene(paciente?.telefonoFijo)) _Telefono('Fijo', paciente!.telefonoFijo!, Icons.phone),
      ];

  void _llamar(BuildContext context) {
    final List<_Telefono> tels = _telefonos;
    if (tels.length == 1) {
      DetalleAccionesExternas.llamar(context, tels.first.numero);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusLarge)),
      ),
      builder: (BuildContext sheetContext) => _ElegirTelefono(telefonos: tels, contextoPagina: context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hay = _telefonos.isNotEmpty;
    return OutlinedButton.icon(
      onPressed: hay ? () => _llamar(context) : null,
      icon: Icon(Icons.call, size: 20, color: hay ? AppColors.primary : AppColors.gray400),
      label: const Text('Llamar'),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        minimumSize: const Size.fromHeight(48),
        textStyle: AppTextStyles.subtitle,
        side: const BorderSide(color: AppColors.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _Telefono {
  const _Telefono(this.tipo, this.numero, this.icon);

  final String tipo;
  final String numero;
  final IconData icon;
}

class _ElegirTelefono extends StatelessWidget {
  const _ElegirTelefono({required this.telefonos, required this.contextoPagina});

  final List<_Telefono> telefonos;

  /// Contexto de la página: sigue montado tras cerrar la hoja
  final BuildContext contextoPagina;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingMedium),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Llamar al paciente', style: AppTextStyles.titleSmall),
              ),
            ),
            for (final _Telefono t in telefonos)
              ListTile(
                minTileHeight: 56,
                leading: Icon(t.icon, color: AppColors.primary),
                title: Text(t.numero, style: AppTextStyles.subtitle),
                subtitle: Text(t.tipo, style: AppTextStyles.caption),
                onTap: () {
                  Navigator.of(context).pop();
                  DetalleAccionesExternas.llamar(contextoPagina, t.numero);
                },
              ),
          ],
        ),
      ),
    );
  }
}
