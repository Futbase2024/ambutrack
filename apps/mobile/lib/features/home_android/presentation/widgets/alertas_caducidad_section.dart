import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/cronometro_arranque.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../caducidades/presentation/bloc/caducidades_bloc.dart';
import '../../../caducidades/presentation/bloc/caducidades_event.dart';
import '../../../caducidades/presentation/bloc/caducidades_state.dart';
import '../../../checklist_ambulancia/data/services/vehiculo_cache_service.dart';
import '../../../checklist_ambulancia/domain/repositories/checklist_repository.dart';
import 'dialogs/alertas_caducidad_dialog.dart';

/// Franja de avisos de caducidad del vehículo asignado
///
/// Solo ocupa espacio si hay productos caducados, críticos o próximos a caducar.
/// Al pulsarla se abre el detalle agrupado por categoría.
class AlertasCaducidadHomeSection extends StatefulWidget {
  const AlertasCaducidadHomeSection({super.key});

  @override
  State<AlertasCaducidadHomeSection> createState() => _AlertasCaducidadHomeSectionState();
}

class _AlertasCaducidadHomeSectionState extends State<AlertasCaducidadHomeSection> {
  String? _vehiculoId;

  @override
  void initState() {
    super.initState();
    _cargarVehiculo();
  }

  Future<void> _cargarVehiculo() async {
    final AuthState authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated || authState.personal == null) {
      return;
    }

    final String personalId = authState.personal!.id;
    final VehiculoCacheService cache = VehiculoCacheService.instance;
    String? vehiculoId = cache.getVehiculoAsignado(personalId);

    if (vehiculoId == null) {
      try {
        vehiculoId = await getIt<ChecklistRepository>().getVehiculoAsignadoHoy(personalId);
        if (vehiculoId != null) {
          cache.setVehiculoAsignado(personalId, vehiculoId);
        }
      } catch (e) {
        debugPrint('❌ AlertasCaducidad: error al obtener vehículo asignado: $e');
      }
    }

    CronometroArranque.marca('Inicio: vehículo para caducidades resuelto');
    if (mounted && vehiculoId != null) {
      setState(() => _vehiculoId = vehiculoId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? vehiculoId = _vehiculoId;
    if (vehiculoId == null) {
      return const SizedBox.shrink();
    }

    return BlocProvider<CaducidadesBloc>(
      create: (_) => getIt<CaducidadesBloc>()..add(CaducidadesEvent.started(vehiculoId: vehiculoId)),
      child: BlocBuilder<CaducidadesBloc, CaducidadesState>(
        builder: (context, state) {
          final List<StockVehiculoEntity> items = state.maybeWhen(
            loaded: (items, _, _, _, _, _, _, _, _) => items,
            orElse: () => const <StockVehiculoEntity>[],
          );
          final _ResumenAlertas resumen = _ResumenAlertas.desde(items);
          if (resumen.total == 0) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _AlertasBanner(resumen: resumen, vehiculoId: vehiculoId),
          );
        },
      ),
    );
  }
}

/// Conteo de productos con aviso de caducidad
class _ResumenAlertas {
  const _ResumenAlertas({required this.items, required this.caducados, required this.criticos});

  factory _ResumenAlertas.desde(List<StockVehiculoEntity> todos) {
    final List<StockVehiculoEntity> items = <StockVehiculoEntity>[];
    int caducados = 0;
    int criticos = 0;
    for (final StockVehiculoEntity item in todos) {
      final String estado = _estado(item);
      if (estado == 'caducado' || estado == 'critico' || estado == 'proximo') {
        items.add(item);
        if (estado == 'caducado') {
          caducados++;
        } else if (estado == 'critico') {
          criticos++;
        }
      }
    }
    return _ResumenAlertas(items: items, caducados: caducados, criticos: criticos);
  }

  final List<StockVehiculoEntity> items;
  final int caducados;
  final int criticos;

  int get total => items.length;
  int get proximos => total - caducados - criticos;

  /// Usa el estado calculado en BD o lo deduce de la fecha de caducidad
  static String _estado(StockVehiculoEntity item) {
    final String? estado = item.estadoCaducidad;
    if (estado != null && estado != 'null') {
      return estado;
    }
    final DateTime? fecha = item.fechaCaducidad;
    if (fecha == null) {
      return 'sin_caducidad';
    }
    final int dias = fecha.difference(DateTime.now()).inDays;
    if (dias < 0) {
      return 'caducado';
    }
    if (dias <= 7) {
      return 'critico';
    }
    return dias <= 30 ? 'proximo' : 'ok';
  }
}

/// Franja visual con el resumen de avisos (diseño Stitch: banner ámbar)
class _AlertasBanner extends StatelessWidget {
  const _AlertasBanner({required this.resumen, required this.vehiculoId});

  final _ResumenAlertas resumen;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(12);

    return Material(
      color: AppColors.warning.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: radio,
        side: BorderSide(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => AlertasCaducidadDialog(items: resumen.items, vehiculoId: vehiculoId),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_rounded, size: 20, color: AppColors.warning),
              ),
              const SizedBox(width: 12),
              Expanded(child: _AlertasTexto(resumen: resumen)),
              const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.warning),
            ],
          ),
        ),
      ),
    );
  }
}

/// Título y desglose de la franja
class _AlertasTexto extends StatelessWidget {
  const _AlertasTexto({required this.resumen});

  final _ResumenAlertas resumen;

  @override
  Widget build(BuildContext context) {
    final int total = resumen.total;
    final List<String> partes = <String>[
      if (resumen.caducados > 0) '${resumen.caducados} caducado${resumen.caducados == 1 ? '' : 's'}',
      if (resumen.criticos > 0) '${resumen.criticos} crítico${resumen.criticos == 1 ? '' : 's'}',
      if (resumen.proximos > 0) '${resumen.proximos} próximo${resumen.proximos == 1 ? '' : 's'}',
    ];
    final String titulo = resumen.caducados > 0 ? 'Material caducado detectado' : 'Material próximo a caducar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: 2),
        Text(
          '$total artículo${total == 1 ? '' : 's'} a revisar en la ambulancia · ${partes.join(' · ')}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(color: AppColors.onSurface),
        ),
      ],
    );
  }
}
