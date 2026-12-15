import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../detalle/detalle_acciones_externas.dart';

/// Cabecera del panel: asa, título con botón cerrar, paciente y llamadas rápidas
class IncidenciaSheetCabecera extends StatelessWidget {
  const IncidenciaSheetCabecera({required this.pacienteNombre, required this.telefonos, super.key});

  final String pacienteNombre;
  final List<String> telefonos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 12, AppSizes.paddingSmall, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              const Expanded(child: Text('¿Qué ha pasado?', style: AppTextStyles.title)),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, size: 22, color: AppColors.onSurface),
                tooltip: 'Cerrar',
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSizes.paddingSmall),
            child: _PacienteLlamadas(pacienteNombre: pacienteNombre, telefonos: telefonos),
          ),
        ],
      ),
    );
  }
}

/// Paciente afectado y botones para llamarle sin salir del panel
class _PacienteLlamadas extends StatelessWidget {
  const _PacienteLlamadas({required this.pacienteNombre, required this.telefonos});

  final String pacienteNombre;
  final List<String> telefonos;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          pacienteNombre,
          style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        for (final String t in telefonos)
          TextButton.icon(
            onPressed: () => DetalleAccionesExternas.llamar(context, t),
            icon: const Icon(Icons.phone, size: 16),
            label: Text('Llamar $t'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 36),
              textStyle: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

/// Opción de mensaje predefinido: chip grande seleccionable, un toque
class MotivoIncidenciaTile extends StatelessWidget {
  const MotivoIncidenciaTile({required this.motivo, required this.seleccionado, required this.onTap, super.key});

  final MotivoIncidenciaTrasladoEntity motivo;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(AppSizes.radiusMedium);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: Material(
        color: seleccionado ? AppColors.error.withValues(alpha: 0.1) : AppColors.surface,
        borderRadius: radio,
        child: InkWell(
          onTap: onTap,
          borderRadius: radio,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(
                color: seleccionado ? AppColors.emergency : AppColors.outline,
                width: seleccionado ? 2 : 1,
              ),
              borderRadius: radio,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    motivo.mensaje,
                    style: AppTextStyles.body.copyWith(fontSize: 14, color: AppColors.onSurface),
                  ),
                ),
                if (motivo.requiereNota)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(Icons.edit_note, color: AppColors.onSurfaceMuted, size: 20),
                  ),
                Icon(
                  seleccionado ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: seleccionado ? AppColors.emergency : AppColors.onSurfaceMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso: el conductor informa, coordinación decide
class IncidenciaAvisoCoordinacion extends StatelessWidget {
  const IncidenciaAvisoCoordinacion({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.info, color: AppColors.info, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Coordinación decidirá cómo continuar',
              style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón inferior del panel: enviar (o actualizar) la incidencia
class IncidenciaSheetBotones extends StatelessWidget {
  const IncidenciaSheetBotones({required this.onEnviar, this.editando = false, super.key});

  final VoidCallback? onEnviar;
  final bool editando;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 8, AppSizes.paddingMedium, 16),
      child: SizedBox(
        width: double.infinity,
        height: AppSizes.buttonHeightLarge,
        child: ElevatedButton.icon(
          onPressed: onEnviar,
          icon: const Icon(Icons.send, size: 20),
          label: Text(editando ? 'Actualizar incidencia' : 'Enviar incidencia'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.emergency,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.gray200,
            disabledForegroundColor: AppColors.gray500,
            textStyle: AppTextStyles.button,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
    );
  }
}
