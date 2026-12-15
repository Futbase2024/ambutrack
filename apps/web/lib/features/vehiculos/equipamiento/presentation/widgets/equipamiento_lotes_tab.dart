import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/presentation/cubit/lotes_linea_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "Lotes" de la ficha de equipamiento: lotes de la línea, el que antes caduca primero
class EquipamientoLotesTab extends StatelessWidget {
  const EquipamientoLotesTab({required this.linea, super.key});

  final StockVehiculoEntity linea;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LotesLineaCubit>(
      create: (BuildContext _) => getIt<LotesLineaCubit>()..cargar(linea.id),
      child: BlocBuilder<LotesLineaCubit, LotesLineaState>(
        builder: (BuildContext context, LotesLineaState s) {
          if (s.cargando) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }
          if (s.error != null) {
            return _Mensaje(
              icon: Icons.error_outline,
              color: AppColors.error,
              texto: s.error!,
              onReintentar: () => context.read<LotesLineaCubit>().cargar(linea.id),
            );
          }
          if (s.lotes.isEmpty) {
            return const _Mensaje(
              icon: Icons.inventory_2_outlined,
              color: AppColors.gray400,
              texto: 'Esta línea no tiene lotes registrados',
            );
          }
          return GestionDetailBody(
            children: <Widget>[
              GestionDetailSection(title: '${s.lotes.length} ${s.lotes.length == 1 ? 'lote' : 'lotes'} · ${s.total} uds'),
              for (int i = 0; i < s.lotes.length; i++) _LoteFila(lote: s.lotes[i], primero: i == 0),
            ],
          );
        },
      ),
    );
  }
}

class _LoteFila extends StatelessWidget {
  const _LoteFila({required this.lote, required this.primero});

  final LoteVehiculoEntity lote;
  final bool primero;

  Color get _color {
    final int? d = lote.diasParaCaducar;
    if (d == null) {
      return AppColors.gray500;
    }
    if (d < 0) {
      return AppColors.error;
    }
    return d < 30 ? AppColors.warning : AppColors.success;
  }

  String get _caducidad {
    final int? d = lote.diasParaCaducar;
    if (d == null) {
      return 'Sin caducidad';
    }
    final String fecha = GestionFormatters.fecha(lote.fechaCaducidad);
    if (d < 0) {
      return '$fecha · caducado';
    }
    return '$fecha · ${d == 0 ? 'hoy' : '$d días'}';
  }

  @override
  Widget build(BuildContext context) {
    final String nombre = (lote.lote ?? '').trim().isEmpty ? 'Sin lote' : lote.lote!;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: primero ? _color.withValues(alpha: 0.5) : AppColors.gray200),
      ),
      child: Row(
        children: <Widget>[
          Container(width: 4, height: 32, decoration: BoxDecoration(color: _color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  primero ? '$nombre  ·  sale primero' : nombre,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.gray900),
                ),
                Text(_caducidad, style: TextStyle(fontSize: 11.5, color: _color)),
              ],
            ),
          ),
          Text('${lote.cantidad} uds', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.icon, required this.color, required this.texto, this.onReintentar});

  final IconData icon;
  final Color color;
  final String texto;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 8),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.gray600)),
            if (onReintentar != null)
              TextButton.icon(onPressed: onReintentar, icon: const Icon(Icons.refresh, size: 16), label: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
