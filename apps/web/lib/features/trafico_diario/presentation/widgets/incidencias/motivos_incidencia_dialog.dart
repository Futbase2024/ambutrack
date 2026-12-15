import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/trafico_diario/domain/repositories/incidencias_servicio_repository.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/motivo_incidencia_form_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Mantenimiento de los mensajes predefinidos que eligen los conductores
Future<void> showMotivosIncidenciaDialog({
  required BuildContext context,
  required IncidenciasServicioRepository repository,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => MotivosIncidenciaDialog(repository: repository),
  );
}

class MotivosIncidenciaDialog extends StatefulWidget {
  const MotivosIncidenciaDialog({required this.repository, super.key});

  final IncidenciasServicioRepository repository;

  @override
  State<MotivosIncidenciaDialog> createState() => _MotivosIncidenciaDialogState();
}

class _MotivosIncidenciaDialogState extends State<MotivosIncidenciaDialog> {
  List<MotivoIncidenciaTrasladoEntity>? _motivos;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final List<MotivoIncidenciaTrasladoEntity> lista = await widget.repository.getMotivos();
      if (mounted) {
        setState(() => _motivos = lista);
      }
    } catch (e) {
      await _error('No se pudieron cargar los mensajes', e);
    }
  }

  Future<void> _editar([MotivoIncidenciaTrasladoEntity? motivo]) async {
    final int siguienteOrden = (_motivos ?? const <MotivoIncidenciaTrasladoEntity>[])
            .fold<int>(0, (int m, MotivoIncidenciaTrasladoEntity e) => e.orden > m && e.orden < 99 ? e.orden : m) +
        1;
    final MotivoIncidenciaTrasladoEntity? datos =
        await showMotivoIncidenciaFormDialog(context: context, motivo: motivo, ordenPorDefecto: siguienteOrden);
    if (datos == null) {
      return;
    }
    await _guardar(
      () => motivo == null ? widget.repository.createMotivo(datos) : widget.repository.updateMotivo(datos),
    );
  }

  Future<void> _eliminar(MotivoIncidenciaTrasladoEntity motivo) async {
    final bool? ok = await showConfirmationDialog(
      context: context,
      title: 'Eliminar mensaje',
      message: '¿Eliminar "${motivo.mensaje}"? Las incidencias ya reportadas conservan el texto.',
      itemDetails: <String, String>{'Código': motivo.codigo},
    );
    if (ok != true) {
      return;
    }
    await _guardar(() => widget.repository.deleteMotivo(motivo.id));
  }

  Future<void> _guardar(Future<Object?> Function() accion) async {
    try {
      await accion();
      await _cargar();
    } catch (e) {
      await _error('No se pudo guardar', e);
    }
  }

  Future<void> _error(String titulo, Object e) async {
    debugPrint('❌ MotivosIncidenciaDialog: $e');
    if (!mounted) {
      return;
    }
    await showResultDialog(context: context, title: titulo, message: '$e', type: ResultType.error);
  }

  @override
  Widget build(BuildContext context) {
    final List<MotivoIncidenciaTrasladoEntity>? motivos = _motivos;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Mensajes predefinidos del conductor',
                      style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gray900),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _editar,
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.spacing),
              Flexible(
                child: motivos == null
                    ? const Center(child: AppLoadingIndicator())
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: motivos.length,
                        separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.gray200),
                        itemBuilder: (_, int i) => _MotivoFila(
                          motivo: motivos[i],
                          onEditar: () => _editar(motivos[i]),
                          onEliminar: () => _eliminar(motivos[i]),
                          onActivo: (bool v) =>
                              _guardar(() => widget.repository.updateMotivo(motivos[i].copyWith(activo: v))),
                        ),
                      ),
              ),
              const SizedBox(height: AppSizes.spacing),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MotivoFila extends StatelessWidget {
  const _MotivoFila({required this.motivo, required this.onEditar, required this.onEliminar, required this.onActivo});

  final MotivoIncidenciaTrasladoEntity motivo;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final ValueChanged<bool> onActivo;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Text('${motivo.orden}', style: GoogleFonts.inter(color: AppColors.gray500)),
      title: Text(
        motivo.mensaje,
        style: GoogleFonts.inter(color: motivo.activo ? AppColors.gray900 : AppColors.gray400),
      ),
      subtitle: Text(
        '${motivo.codigo}${motivo.requiereNota ? ' · requiere nota' : ''}',
        style: GoogleFonts.inter(fontSize: 12, color: AppColors.gray500),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Tooltip(message: 'Activo', child: Switch(value: motivo.activo, onChanged: onActivo)),
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined, color: AppColors.secondaryLight),
            onPressed: onEditar,
          ),
          IconButton(
            tooltip: 'Eliminar',
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: onEliminar,
          ),
        ],
      ),
    );
  }
}
