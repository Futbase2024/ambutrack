import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Callbacks de las acciones de coordinación sobre una incidencia
class DetalleIncidenciaCallbacks {
  const DetalleIncidenciaCallbacks({
    required this.onGestionar,
    required this.onEditar,
    required this.onMarcarError,
    required this.onRevertir,
  });

  final ValueChanged<IncidenciaTrasladoEntity> onGestionar;
  final ValueChanged<IncidenciaTrasladoEntity> onEditar;
  final ValueChanged<IncidenciaTrasladoEntity> onMarcarError;
  final ValueChanged<IncidenciaTrasladoEntity> onRevertir;
}

/// Botones según el estado de la incidencia:
/// - pendiente: Editar · Registrada por error · Gestionar
/// - resuelta sin efecto en el traslado: Registrada por error
/// - resuelta que cambió el traslado: Revertir decisión
class DetalleIncidenciaAcciones extends StatelessWidget {
  const DetalleIncidenciaAcciones({required this.incidencia, required this.callbacks, super.key});

  final IncidenciaTrasladoEntity incidencia;
  final DetalleIncidenciaCallbacks callbacks;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity i = incidencia;
    final List<Widget> botones = <Widget>[
      if (i.pendiente)
        _BotonTexto(
          texto: 'Editar',
          icono: Icons.edit_outlined,
          color: AppColors.secondaryLight,
          onPressed: () => callbacks.onEditar(i),
        ),
      if (i.admiteMarcarError)
        _BotonTexto(
          texto: 'Registrada por error',
          icono: Icons.do_not_disturb_on_outlined,
          color: AppColors.gray600,
          onPressed: () => callbacks.onMarcarError(i),
        ),
      if (i.decisionCambioTraslado)
        Tooltip(
          message: i.revertible
              ? 'Deshace la decisión en el traslado y deja la incidencia pendiente'
              : 'Resuelta antes de poder revertirse: corrige el traslado desde "Editar"',
          child: _BotonTexto(
            texto: 'Revertir decisión',
            icono: Icons.undo_rounded,
            color: AppColors.info,
            onPressed: i.revertible ? () => callbacks.onRevertir(i) : null,
          ),
        ),
      if (i.pendiente) _BotonGestionar(onPressed: () => callbacks.onGestionar(i)),
    ];
    if (botones.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 4, children: botones),
    );
  }
}

class _BotonTexto extends StatelessWidget {
  const _BotonTexto({required this.texto, required this.icono, required this.color, required this.onPressed});

  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 16),
      label: Text(texto, style: GoogleFonts.inter(fontSize: 12)),
      style: TextButton.styleFrom(foregroundColor: color),
    );
  }
}

class _BotonGestionar extends StatelessWidget {
  const _BotonGestionar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.gavel_rounded, size: 16),
      label: Text('Gestionar', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.warning,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

/// Botón de la cabecera de la sección para registrar una incidencia nueva
class RegistrarIncidenciaBoton extends StatelessWidget {
  const RegistrarIncidenciaBoton({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add, size: 14),
      label: Text('Registrar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600)),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.warning,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 24),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
