import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../cubit/its_flota_cubit.dart';
import 'its_estado_tile.dart';

/// Tarjeta del Inicio con las ITS próximas a vencer, caducadas o desfavorables
class ItsInicioTarjeta extends StatelessWidget {
  const ItsInicioTarjeta({super.key, required this.rutaIts});

  /// Lista de ITS del modo actual (el detalle es `rutaIts/:vehiculoId`)
  final String rutaIts;

  static const int _maximo = 5;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ItsFlotaCubit>(
      create: (_) => getIt<ItsFlotaCubit>()..cargar(),
      child: BlocBuilder<ItsFlotaCubit, ItsFlotaState>(
        builder: (BuildContext context, ItsFlotaState state) {
          final List<ItsEstadoVehiculoEntity> atencion = state.requierenAtencion;
          final int bloqueados = atencion.where((ItsEstadoVehiculoEntity e) => e.estado.bloqueaAsignacion).length;
          return JefaturaSeccion(
            titulo: 'ITS (inspección técnico-sanitaria)',
            icono: Icons.verified_outlined,
            color: bloqueados > 0 ? AppColors.error : AppColors.warning,
            accion: TextButton(onPressed: () => context.push<void>(rutaIts), child: const Text('Ver todas')),
            child: switch (state.carga) {
              CargaJefatura.cargando => const Center(child: CircularProgressIndicator()),
              CargaJefatura.error => JefaturaVacio(state.error ?? 'No se ha podido cargar.'),
              CargaJefatura.listo when atencion.isEmpty => const JefaturaVacio('Todas las ITS están en vigor.'),
              CargaJefatura.listo => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (bloqueados > 0) ...<Widget>[
                    JefaturaBadge(
                      AppBadgeEstilo.error('$bloqueados vehículo${bloqueados == 1 ? '' : 's'} sin poder asignarse'),
                    ),
                    const SizedBox(height: 4),
                  ],
                  for (final ItsEstadoVehiculoEntity e in atencion.take(_maximo))
                    ItsEstadoTile(
                      estado: e,
                      compacta: true,
                      onTap: () => context.push<void>('$rutaIts/${e.vehiculoId}'),
                    ),
                ],
              ),
            },
          );
        },
      ),
    );
  }
}
