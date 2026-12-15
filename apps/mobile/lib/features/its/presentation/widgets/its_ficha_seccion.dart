import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../cubit/its_vehiculo_cubit.dart';
import '../utils/its_formato.dart';

/// Sección "ITS" de la ficha de un vehículo: estado actual y acceso al detalle (historial, alta, certificado)
class ItsFichaSeccion extends StatelessWidget {
  const ItsFichaSeccion({super.key, required this.vehiculoId, required this.rutaIts});

  final String vehiculoId;

  /// Lista de ITS del modo actual (el detalle es `rutaIts/:vehiculoId`)
  final String rutaIts;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ItsVehiculoCubit>(
      create: (_) => getIt<ItsVehiculoCubit>()..cargar(vehiculoId),
      child: BlocBuilder<ItsVehiculoCubit, ItsVehiculoState>(
        builder: (BuildContext context, ItsVehiculoState state) {
          final ItsEstadoVehiculoEntity? e = state.estado;
          final ItsEstado situacion = e?.estado ?? ItsEstado.sinIts;
          return JefaturaSeccion(
            titulo: 'ITS',
            icono: Icons.verified_outlined,
            color: colorEstadoIts(situacion),
            accion: TextButton(
              onPressed: () async {
                await context.push<void>('$rutaIts/$vehiculoId');
                if (context.mounted) {
                  await context.read<ItsVehiculoCubit>().cargar(vehiculoId);
                }
              },
              child: const Text('Gestionar'),
            ),
            child: switch (state.carga) {
              CargaJefatura.cargando => const LinearProgressIndicator(),
              CargaJefatura.error => JefaturaVacio(state.error ?? 'No se ha podido cargar la ITS.'),
              CargaJefatura.listo => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  JefaturaBadge(estiloEstadoIts(situacion, dias: e?.diasRestantes)),
                  const SizedBox(height: 8),
                  if (e?.fechaVencimiento != null)
                    JefaturaDato(etiqueta: 'Vencimiento', valor: formatoFechaIts.format(e!.fechaVencimiento!)),
                  JefaturaDato(etiqueta: 'Renovación', valor: 'Cada ${state.intervaloMeses} meses'),
                  if (situacion.bloqueaAsignacion) JefaturaBadge(AppBadgeEstilo.error('No asignable a servicios')),
                ],
              ),
            },
          );
        },
      ),
    );
  }
}
