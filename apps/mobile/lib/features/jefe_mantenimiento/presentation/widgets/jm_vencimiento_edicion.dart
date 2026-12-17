import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/jm_vencimientos_cubit.dart';
import 'jm_nota_dialog.dart';
import 'jm_vencimiento_acciones.dart';

/// Bloque "Editar" del detalle: fecha de vencimiento, fecha de posposición y nota
class JmVencimientoEdicion extends StatelessWidget {
  const JmVencimientoEdicion({super.key, required this.alerta});

  final AlertaMantenimientoEntity alerta;

  static final DateFormat _f = DateFormat('d MMM y', 'es');

  static DateTime get _hoy {
    final DateTime a = DateTime.now();
    return DateTime(a.year, a.month, a.day);
  }

  Future<DateTime?> _elegirFecha(
    BuildContext context, {
    required DateTime inicial,
    required DateTime desde,
    String? ayuda,
  }) {
    return showDatePicker(
      context: context,
      initialDate: inicial.isBefore(desde) ? desde : inicial,
      firstDate: desde,
      lastDate: DateTime(_hoy.year + 10, 12, 31),
      helpText: ayuda,
      cancelText: 'Cancelar',
      confirmText: 'Guardar',
    );
  }

  Future<void> _editarVencimiento(BuildContext context) async {
    final DateTime? limite = alerta.fechaLimite?.toLocal();
    final DateTime? fecha = await _elegirFecha(
      context,
      inicial: limite ?? _hoy,
      desde: DateTime(_hoy.year - 1, _hoy.month, _hoy.day),
      ayuda: 'Nueva fecha de ${alerta.tipo.displayName}',
    );
    if (fecha == null || !context.mounted) {
      return;
    }
    await ejecutarGestionVencimiento(
      context,
      (JmVencimientosCubit c) => c.cambiarFecha(alerta, fecha),
      'La fecha de ${alerta.tipo.displayName.toLowerCase()} es ahora el ${_f.format(fecha)}. '
      '${fecha.difference(_hoy).inDays > 30 ? 'Al quedar a más de 30 días, deja de aparecer en vencimientos.' : ''}',
    );
  }

  Future<void> _editarPosposicion(BuildContext context) async {
    final DateTime manana = _hoy.add(const Duration(days: 1));
    final DateTime? fecha = await _elegirFecha(
      context,
      inicial: alerta.pospuestaHasta?.toLocal() ?? manana.add(const Duration(days: 6)),
      desde: manana,
      ayuda: 'Pospuesta hasta',
    );
    if (fecha == null || !context.mounted) {
      return;
    }
    await ejecutarGestionVencimiento(
      context,
      (JmVencimientosCubit c) => c.posponer(alerta.id, fecha),
      'El aviso queda pospuesto hasta el ${_f.format(fecha)}.',
    );
  }

  Future<void> _editarNota(BuildContext context) async {
    final String? nota = await mostrarNotaDialog(context, inicial: alerta.nota ?? '');
    if (nota == null || !context.mounted) {
      return;
    }
    await ejecutarGestionVencimiento(
      context,
      (JmVencimientosCubit c) => c.guardarNota(alerta.id, nota),
      nota.trim().isEmpty ? 'Se ha borrado la nota.' : 'La nota se ha guardado.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((JmVencimientosCubit c) => c.state.guardando);
    final DateTime? limite = alerta.fechaLimite;
    final DateTime? hasta = alerta.pospuestaHasta;
    final String? nota = alerta.nota?.trim();
    return AppTarjeta(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: <Widget>[
          if (JmVencimientosCubit.fechaEditable(alerta))
            _FilaEditable(
              icono: Icons.event_outlined,
              etiqueta: 'Fecha de vencimiento',
              valor: limite == null ? 'Sin fecha' : _f.format(limite.toLocal()),
              onTap: guardando ? null : () => _editarVencimiento(context),
            ),
          if (alerta.estado == EstadoAlertaMantenimiento.pospuesta)
            _FilaEditable(
              icono: Icons.snooze_outlined,
              etiqueta: 'Pospuesta hasta',
              valor: hasta == null ? 'Sin fecha' : _f.format(hasta.toLocal()),
              onTap: guardando ? null : () => _editarPosposicion(context),
            ),
          _FilaEditable(
            icono: Icons.sticky_note_2_outlined,
            etiqueta: 'Nota',
            valor: (nota == null || nota.isEmpty) ? 'Añadir una nota' : nota,
            atenuado: nota == null || nota.isEmpty,
            onTap: guardando ? null : () => _editarNota(context),
          ),
        ],
      ),
    );
  }
}

class _FilaEditable extends StatelessWidget {
  const _FilaEditable({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    required this.onTap,
    this.atenuado = false,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;
  final VoidCallback? onTap;
  final bool atenuado;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(icono, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                  const SizedBox(height: 2),
                  Text(
                    valor,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: atenuado ? AppColors.onSurfaceMuted : AppColors.onSurface,
                      fontWeight: atenuado ? FontWeight.w400 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.edit_outlined, size: 18, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}
