import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/checklist_hoy_cubit.dart';
import '../models/home_datos_turno.dart';
import '../models/pendiente_inicio.dart';

/// Panel "Pendientes de hoy" de Inicio: turno sin iniciar, sin cerrar o pasado de hora y
/// checklist pre-servicio. No ocupa espacio si no hay nada pendiente.
///
/// Requiere un [ChecklistHoyCubit] por encima en el árbol.
class HomePendientes extends StatelessWidget {
  const HomePendientes({super.key, required this.turno, required this.oficina, this.personalId});

  final HomeDatosTurno turno;
  final bool oficina;
  final String? personalId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChecklistHoyCubit, bool?>(
      builder: (BuildContext context, bool? checklistHecho) {
        final List<PendienteInicio> pendientes = PendienteInicio.calcular(
          turno: turno,
          checklistHecho: checklistHecho,
          oficina: oficina,
          ahora: DateTime.now(),
        );
        if (pendientes.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Pendientes de hoy', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
              const SizedBox(height: 12),
              for (final PendienteInicio p in pendientes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PendienteTile(pendiente: p, onTap: () => _abrir(context, p)),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Abre la pantalla que lo resuelve y, al volver, recomprueba el checklist
  Future<void> _abrir(BuildContext context, PendienteInicio p) async {
    final ChecklistHoyCubit cubit = context.read<ChecklistHoyCubit>();
    await context.push<void>(p.ruta);
    final String? id = personalId;
    if (id != null && !oficina) {
      await cubit.cargar(id);
    }
  }
}

class _PendienteTile extends StatelessWidget {
  const _PendienteTile({required this.pendiente, required this.onTap});

  final PendienteInicio pendiente;
  final VoidCallback onTap;

  (Color, IconData) get _estilo => switch (pendiente.tipo) {
        TipoPendienteInicio.turnoSinIniciar => (AppColors.primary, Icons.fingerprint_rounded),
        TipoPendienteInicio.turnoSinCerrar => (AppColors.error, Icons.logout_rounded),
        TipoPendienteInicio.turnoExcedido => (AppColors.error, Icons.timer_off_outlined),
        TipoPendienteInicio.checklistPreServicio => (AppColors.warning, Icons.fact_check_outlined),
      };

  /// Turno pasado de hora: fondo teñido y borde marcado para que no pase desapercibido
  bool get _alerta => pendiente.tipo == TipoPendienteInicio.turnoExcedido;

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icono) = _estilo;
    return AppTarjeta(
      onTap: onTap,
      colorBorde: color.withValues(alpha: _alerta ? 0.8 : 0.4),
      colorFondo: _alerta ? color.withValues(alpha: 0.06) : null,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color.withValues(alpha: _alerta ? 0.16 : 0.1), shape: BoxShape.circle),
            child: Icon(icono, size: 24, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(pendiente.titulo, style: AppTextStyles.subtitle.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(
                  pendiente.detalle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: _alerta ? AppColors.onSurface : AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: color),
        ],
      ),
    );
  }
}
