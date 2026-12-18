import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/recorrido_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/capa_rutas_guardadas.dart';
import 'package:flutter/material.dart';

/// Vista del mapa por vehículo (filtros Asignados / En curso): un color por conductor,
/// su recorrido del día con las paradas numeradas y la leyenda de colores.
class MapaPorVehiculo {
  MapaPorVehiculo(List<TrasladoEntity> todos) : colores = _asignarColores(todos);

  /// Color de cada conductor; se calcula con todos los del día para que no cambie al filtrar
  final Map<String, Color> colores;

  Color? colorDe(TrasladoEntity t) => t.idConductor == null ? null : colores[t.idConductor];

  static Map<String, Color> _asignarColores(List<TrasladoEntity> todos) {
    final List<String> ids = <String>{
      for (final TrasladoEntity t in todos)
        if (t.idConductor != null) t.idConductor!,
    }.toList()
      ..sort();
    return <String, Color>{
      for (int i = 0; i < ids.length; i++) ids[i]: coloresRutaMapa[i % coloresRutaMapa.length],
    };
  }

  /// Recorrido de cada conductor en línea recta; con uno [seleccionado] ese no se pinta
  /// (lo dibuja su capa por carretera) y el resto se atenúa
  List<RutaGuardadaMapa> rutas(List<TrasladoEntity> visibles, PuntoTraslado punto, {String? seleccionado}) =>
      <RutaGuardadaMapa>[
        for (final RecorridoVehiculo r in RecorridoVehiculo.porConductor(visibles, punto).values)
          if (r.idConductor != seleccionado)
            RutaGuardadaMapa(
              conductor: r.idConductor,
              color: (colores[r.idConductor] ?? AppColors.primary).withValues(alpha: seleccionado == null ? 1 : 0.3),
              puntos: r.puntos,
            ),
      ];

  /// Una línea por vehículo de los [visibles]: color, matrícula · conductor y nº de traslados
  List<VehiculoLeyenda> leyenda(List<TrasladoEntity> visibles, PlanificarTrasladoValores valores) {
    final Map<String, List<TrasladoEntity>> porConductor = <String, List<TrasladoEntity>>{};
    for (final TrasladoEntity t in visibles.where((TrasladoEntity t) => t.idConductor != null)) {
      porConductor.putIfAbsent(t.idConductor!, () => <TrasladoEntity>[]).add(t);
    }
    return <VehiculoLeyenda>[
      for (final MapEntry<String, List<TrasladoEntity>> e in porConductor.entries)
        VehiculoLeyenda(
          idConductor: e.key,
          color: colores[e.key] ?? AppColors.primary,
          texto: textoVehiculo(e.value.first, valores),
          traslados: e.value.length,
        ),
    ]..sort((VehiculoLeyenda a, VehiculoLeyenda b) => a.texto.compareTo(b.texto));
  }

  /// "MATRÍCULA · CONDUCTOR" del traslado
  static String textoVehiculo(TrasladoEntity t, PlanificarTrasladoValores valores) =>
      <String>[valores.matricula(t), valores.conductor(t)].where((String s) => s.trim().isNotEmpty).join(' · ');
}

/// Vehículo en la leyenda del mapa
class VehiculoLeyenda {
  const VehiculoLeyenda({required this.idConductor, required this.color, required this.texto, required this.traslados});

  final String idConductor;
  final Color color;
  final String texto;
  final int traslados;
}

/// Leyenda de vehículos del mapa: color, matrícula · conductor y cuántos traslados lleva
class LeyendaVehiculosMapa extends StatelessWidget {
  const LeyendaVehiculosMapa({required this.vehiculos, required this.onElegir, this.seleccionado, super.key});

  final List<VehiculoLeyenda> vehiculos;
  final String? seleccionado;

  /// Pulsar un vehículo lo selecciona (o lo deselecciona si ya lo estaba)
  final ValueChanged<String> onElegir;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340, maxHeight: 220),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.gray200),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final VehiculoLeyenda v in vehiculos)
              _FilaLeyenda(
                vehiculo: v,
                seleccionado: v.idConductor == seleccionado,
                atenuado: seleccionado != null && v.idConductor != seleccionado,
                onTap: () => onElegir(v.idConductor),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilaLeyenda extends StatelessWidget {
  const _FilaLeyenda({required this.vehiculo, required this.seleccionado, required this.atenuado, required this.onTap});

  final VehiculoLeyenda vehiculo;
  final bool seleccionado;
  final bool atenuado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final VehiculoLeyenda v = vehiculo;
    return Tooltip(
      message: seleccionado ? 'Quitar selección' : 'Ver recorrido y detalle',
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: seleccionado ? v.color.withValues(alpha: 0.12) : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Opacity(
            opacity: atenuado ? 0.45 : 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(width: 14, height: 4, decoration: BoxDecoration(color: v.color, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    v.texto.isEmpty ? 'Sin datos del vehículo' : v.texto,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
                      color: AppColors.gray800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text('(${v.traslados})', style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
