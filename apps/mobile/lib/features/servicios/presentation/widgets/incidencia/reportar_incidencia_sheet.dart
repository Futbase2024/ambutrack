import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'reportar_incidencia_partes.dart';

/// Lo que elige el conductor en el panel
class ReporteIncidenciaDatos {
  const ReporteIncidenciaDatos({required this.motivo, this.nota});

  final MotivoIncidenciaTrasladoEntity motivo;
  final String? nota;
}

/// Panel inferior: mensaje predefinido (1 toque) + nota opcional + enviar
class ReportarIncidenciaSheet extends StatefulWidget {
  const ReportarIncidenciaSheet({
    required this.motivos,
    required this.pacienteNombre,
    required this.telefonos,
    this.motivoInicialId,
    this.notaInicial,
    super.key,
  });

  final List<MotivoIncidenciaTrasladoEntity> motivos;
  final String pacienteNombre;
  final List<String> telefonos;

  /// Al editar: mensaje y nota actuales
  final String? motivoInicialId;
  final String? notaInicial;

  static Future<ReporteIncidenciaDatos?> mostrar(
    BuildContext context, {
    required List<MotivoIncidenciaTrasladoEntity> motivos,
    required String pacienteNombre,
    required List<String> telefonos,
    String? motivoInicialId,
    String? notaInicial,
  }) {
    return showModalBottomSheet<ReporteIncidenciaDatos>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusLarge)),
      ),
      builder: (_) => ReportarIncidenciaSheet(
        motivos: motivos,
        pacienteNombre: pacienteNombre,
        telefonos: telefonos,
        motivoInicialId: motivoInicialId,
        notaInicial: notaInicial,
      ),
    );
  }

  @override
  State<ReportarIncidenciaSheet> createState() => _ReportarIncidenciaSheetState();
}

class _ReportarIncidenciaSheetState extends State<ReportarIncidenciaSheet> {
  final TextEditingController _nota = TextEditingController();
  MotivoIncidenciaTrasladoEntity? _motivo;

  bool get _puedeEnviar {
    final MotivoIncidenciaTrasladoEntity? m = _motivo;
    return m != null && (!m.requiereNota || _nota.text.trim().isNotEmpty);
  }

  @override
  void initState() {
    super.initState();
    _nota.text = widget.notaInicial ?? '';
    for (final MotivoIncidenciaTrasladoEntity m in widget.motivos) {
      if (m.id == widget.motivoInicialId) _motivo = m;
    }
    _nota.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  void _enviar() {
    Navigator.of(context).pop(ReporteIncidenciaDatos(motivo: _motivo!, nota: _nota.text));
  }

  @override
  Widget build(BuildContext context) {
    final double alto = MediaQuery.sizeOf(context).height * 0.9;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: alto),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              IncidenciaSheetCabecera(pacienteNombre: widget.pacienteNombre, telefonos: widget.telefonos),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.paddingMedium,
                    AppSizes.paddingSmall,
                    AppSizes.paddingMedium,
                    AppSizes.paddingSmall,
                  ),
                  children: <Widget>[
                    for (final MotivoIncidenciaTrasladoEntity m in widget.motivos)
                      MotivoIncidenciaTile(
                        motivo: m,
                        seleccionado: _motivo?.id == m.id,
                        onTap: () => setState(() => _motivo = m),
                      ),
                    const SizedBox(height: AppSizes.spacingSmall),
                    _CampoNota(controller: _nota, obligatoria: _motivo?.requiereNota ?? false),
                    const SizedBox(height: AppSizes.spacingMedium),
                    const IncidenciaAvisoCoordinacion(),
                  ],
                ),
              ),
              IncidenciaSheetBotones(
                onEnviar: _puedeEnviar ? _enviar : null,
                editando: widget.motivoInicialId != null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampoNota extends StatelessWidget {
  const _CampoNota({required this.controller, required this.obligatoria});

  final TextEditingController controller;
  final bool obligatoria;

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.outline),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          obligatoria ? 'Comentario (obligatorio)' : 'Comentario (opcional)',
          style: AppTextStyles.caption.copyWith(
            fontSize: 13,
            color: obligatoria ? AppColors.warning : AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.newline,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400),
          decoration: InputDecoration(
            hintText: 'Añade detalles para coordinación...',
            hintStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: borde,
            enabledBorder: borde,
            focusedBorder: borde.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 2)),
          ),
        ),
      ],
    );
  }
}
