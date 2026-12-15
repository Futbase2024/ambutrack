import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Datos de la incidencia, del traslado y teléfonos de contacto
class GestionarIncidenciaResumen extends StatelessWidget {
  const GestionarIncidenciaResumen({required this.incidencia, super.key});

  final IncidenciaTrasladoEntity incidencia;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity i = incidencia;
    final TextStyle base = GoogleFonts.inter(fontSize: 13, color: AppColors.gray700, height: 1.4);
    return Container(
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            IncidenciaServicioFormato.resumenTraslado(i.traslado),
            style: base.copyWith(fontWeight: FontWeight.w700, color: AppColors.gray900, fontSize: 14),
          ),
          Text(
            '${i.traslado?.matriculaVehiculo ?? 'Sin vehículo'} · ${i.reportadoPorNombre} · '
            'reportado ${IncidenciaServicioFormato.fechaHora(i.fechaReporte)} '
            '(${IncidenciaServicioFormato.haceMinutos(i.fechaReporte)})',
            style: base.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text('"${i.mensaje}"', style: base.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
          if (i.notaConductor != null) Text('Nota: ${i.notaConductor}', style: base),
          if (i.traslado?.telefonos.isNotEmpty ?? false) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: <Widget>[
                for (final TelefonoContacto t in i.traslado!.telefonos)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.phone, size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      SelectableText('${t.numero} (${t.etiqueta})', style: base.copyWith(color: AppColors.primary)),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Opciones de resolución (una por fila, con explicación)
class GestionarIncidenciaOpciones extends StatelessWidget {
  const GestionarIncidenciaOpciones({required this.seleccionada, required this.onChanged, super.key});

  final ResolucionIncidenciaTraslado? seleccionada;
  final ValueChanged<ResolucionIncidenciaTraslado> onChanged;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<ResolucionIncidenciaTraslado>(
      groupValue: seleccionada,
      onChanged: (ResolucionIncidenciaTraslado? v) => v == null ? null : onChanged(v),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('¿Qué hacemos?', style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.gray800)),
          for (final ResolucionIncidenciaTraslado r in ResolucionIncidenciaTraslado.deCoordinacion)
            RadioListTile<ResolucionIncidenciaTraslado>(
              value: r,
              dense: true,
              contentPadding: EdgeInsets.zero,
              secondary: Icon(IncidenciaServicioFormato.icono(r), color: IncidenciaServicioFormato.color(r)),
              title: Text(r.accion, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                IncidenciaServicioFormato.descripcion(r),
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.gray600),
              ),
            ),
        ],
      ),
    );
  }
}

/// Selector de la nueva hora (reprogramar)
class GestionarIncidenciaHora extends StatelessWidget {
  const GestionarIncidenciaHora({required this.hora, required this.onElegir, super.key});

  final TimeOfDay? hora;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    final TimeOfDay? h = hora;
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: onElegir,
        icon: const Icon(Icons.schedule),
        label: Text(h == null ? 'Elegir nueva hora' : 'Nueva hora: ${h.format(context)}'),
      ),
    );
  }
}

/// Cancelar / Confirmar y avisar
class GestionarIncidenciaBotones extends StatelessWidget {
  const GestionarIncidenciaBotones({
    required this.guardando,
    required this.onCancelar,
    required this.onConfirmar,
    this.textoConfirmar = 'Confirmar y avisar',
    this.iconoConfirmar = Icons.send,
    super.key,
  });

  final bool guardando;
  final VoidCallback onCancelar;
  final VoidCallback? onConfirmar;
  final String textoConfirmar;
  final IconData iconoConfirmar;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        OutlinedButton(
          onPressed: guardando ? null : onCancelar,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: forma,
          ),
          child: const Text('Cancelar'),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: onConfirmar,
          icon: guardando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Icon(iconoConfirmar),
          label: Text(guardando ? 'Guardando…' : textoConfirmar),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: forma,
          ),
        ),
      ],
    );
  }
}
