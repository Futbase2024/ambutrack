import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../routes/responsable_farmacia_routes.dart';
import '../cubit/rf_inicio_cubit.dart';
import '../utils/rf_formato.dart';
import 'rf_inicio_secciones.dart';

/// "Oxígeno e ITS en flota": botellas bajo el umbral e ITS que vencen pronto o caducadas
class RfFlotaAvisosSeccion extends StatelessWidget {
  const RfFlotaAvisosSeccion({super.key, required this.state});

  final RfInicioState state;

  static const int _maximo = 6;

  String _vehiculo(String? id, {String? matricula, String? indicativo}) {
    final VehiculoEntity? v = id == null ? null : state.vehiculos[id];
    return v == null ? rfEtiquetaVehiculo(indicativo: indicativo, matricula: matricula) : etiquetaVehiculo(v);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> filas = <Widget>[
      for (final BotellaOxigenoEntity b in state.botellasBajas)
        RfFilaAviso(
          titulo: _vehiculo(b.vehiculoId, matricula: b.matricula, indicativo: b.numeroInterno),
          tituloMono: true,
          detalle: '${rfNombreBotella(b)} al ${rfNivelBotella(b)}',
          badge: AppBadgeEstilo.error('Falta'),
          onTap: b.vehiculoId == null ? null : () => context.push<void>('$rutaFlotaFarmacia/${b.vehiculoId}'),
        ),
      for (final ItsEstadoVehiculoEntity e in state.itsAvisos)
        RfFilaAviso(
          titulo: _vehiculo(e.vehiculoId, matricula: e.matricula),
          tituloMono: true,
          detalle: _textoIts(e),
          badge: e.estado.bloqueaAsignacion ? AppBadgeEstilo.error('Caducada') : AppBadgeEstilo.aviso('Caduca pronto'),
          onTap: () => context.push<void>('$rutaFlotaFarmacia/${e.vehiculoId}'),
        ),
    ];
    return JefaturaBloque(
      titulo: 'Oxígeno e ITS en flota',
      child: filas.isEmpty
          ? const JefaturaTodoEnOrden('Botellas por encima del mínimo e ITS al día.')
          : JefaturaListaTarjeta(filas: filas.take(_maximo).toList()),
    );
  }

  static String _textoIts(ItsEstadoVehiculoEntity e) {
    if (e.estado == ItsEstado.desfavorable) {
      return 'ITS desfavorable';
    }
    final int? d = e.diasRestantes;
    if (d == null || d < 0) {
      return 'ITS caducada';
    }
    return d == 0 ? 'ITS vence hoy' : 'ITS vence en $d día${d == 1 ? '' : 's'}';
  }
}
