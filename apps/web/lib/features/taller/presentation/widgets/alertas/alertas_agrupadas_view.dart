import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_presentacion.dart';
import 'package:flutter/material.dart';

/// Texto del grupo de las alertas sin vehículo
const String _sinVehiculo = 'Sin vehículo';

/// Alertas agrupadas por vehículo (grupos ordenados por su alerta más grave)
List<MapEntry<String, List<AlertaMantenimientoEntity>>> agruparAlertasPorVehiculo(
  List<AlertaMantenimientoEntity> alertas,
) {
  final Map<String, List<AlertaMantenimientoEntity>> grupos = <String, List<AlertaMantenimientoEntity>>{};
  for (final AlertaMantenimientoEntity a in alertas) {
    grupos.putIfAbsent(a.vehiculoMatricula ?? _sinVehiculo, () => <AlertaMantenimientoEntity>[]).add(a);
  }
  int peor(List<AlertaMantenimientoEntity> l) =>
      l.map((AlertaMantenimientoEntity a) => a.severidad.index).reduce((int x, int y) => x < y ? x : y);
  return grupos.entries.toList()
    ..sort((MapEntry<String, List<AlertaMantenimientoEntity>> a, MapEntry<String, List<AlertaMantenimientoEntity>> b) {
      final int porSeveridad = peor(a.value).compareTo(peor(b.value));
      return porSeveridad != 0 ? porSeveridad : a.key.compareTo(b.key);
    });
}

/// Vista de alertas agrupadas por vehículo, con casillas para acciones masivas
class AlertasAgrupadasView extends StatelessWidget {
  const AlertasAgrupadasView({
    required this.alertas,
    required this.checkedIds,
    required this.onCheckedChanged,
    required this.selectedId,
    required this.onSelect,
    required this.onOpen,
    super.key,
  });

  final List<AlertaMantenimientoEntity> alertas;
  final Set<String> checkedIds;
  final ValueChanged<Set<String>> onCheckedChanged;
  final String? selectedId;
  final ValueChanged<AlertaMantenimientoEntity> onSelect;
  final ValueChanged<AlertaMantenimientoEntity> onOpen;

  void _toggle(Iterable<String> ids, bool marcar) {
    final Set<String> next = Set<String>.of(checkedIds);
    if (marcar) {
      next.addAll(ids);
    } else {
      next.removeAll(ids);
    }
    onCheckedChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    if (alertas.isEmpty) {
      return const Center(
        child: Text('Ninguna alerta que mostrar', style: TextStyle(fontSize: 13, color: AppColors.gray500)),
      );
    }
    final List<Object> filas = <Object>[
      for (final MapEntry<String, List<AlertaMantenimientoEntity>> g in agruparAlertasPorVehiculo(alertas)) ...<Object>[
        g,
        ...g.value,
      ],
    ];
    return ListView.builder(
      itemCount: filas.length,
      itemBuilder: (BuildContext context, int i) {
        final Object fila = filas[i];
        if (fila is AlertaMantenimientoEntity) {
          return _AlertaFila(
            alerta: fila,
            marcada: checkedIds.contains(fila.id),
            seleccionada: fila.id == selectedId,
            onMarcar: (bool v) => _toggle(<String>[fila.id], v),
            onSelect: () => onSelect(fila),
            onOpen: () => onOpen(fila),
          );
        }
        final MapEntry<String, List<AlertaMantenimientoEntity>> g =
            fila as MapEntry<String, List<AlertaMantenimientoEntity>>;
        final Iterable<String> ids = g.value.map((AlertaMantenimientoEntity a) => a.id);
        final int marcadas = ids.where(checkedIds.contains).length;
        return _GrupoCabecera(
          titulo: g.key,
          alertas: g.value,
          marcado: marcadas == 0 ? false : (marcadas == g.value.length ? true : null),
          onMarcar: (bool v) => _toggle(ids, v),
        );
      },
    );
  }
}

class _GrupoCabecera extends StatelessWidget {
  const _GrupoCabecera({required this.titulo, required this.alertas, required this.marcado, required this.onMarcar});

  final String titulo;
  final List<AlertaMantenimientoEntity> alertas;

  /// null = parcialmente marcado
  final bool? marcado;
  final ValueChanged<bool> onMarcar;

  @override
  Widget build(BuildContext context) {
    final int criticas = alertas
        .where((AlertaMantenimientoEntity a) => a.severidad == SeveridadAlertaMantenimiento.critica)
        .length;
    return Container(
      color: AppColors.gray100,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: <Widget>[
          Checkbox(
            value: marcado,
            tristate: true,
            visualDensity: VisualDensity.compact,
            activeColor: AppColors.primary,
            onChanged: (bool? _) => onMarcar(marcado != true),
          ),
          const Icon(Icons.local_shipping_outlined, size: 18, color: AppColors.gray700),
          const SizedBox(width: 8),
          Text(
            titulo,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const SizedBox(width: 12),
          Text(
            '${alertas.length} ${alertas.length == 1 ? 'alerta' : 'alertas'}',
            style: const TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
          if (criticas > 0) ...<Widget>[
            const SizedBox(width: 12),
            GestionDotLabel(label: '$criticas críticas', color: AppColors.error),
          ],
        ],
      ),
    );
  }
}

class _AlertaFila extends StatelessWidget {
  const _AlertaFila({
    required this.alerta,
    required this.marcada,
    required this.seleccionada,
    required this.onMarcar,
    required this.onSelect,
    required this.onOpen,
  });

  final AlertaMantenimientoEntity alerta;
  final bool marcada;
  final bool seleccionada;
  final ValueChanged<bool> onMarcar;
  final VoidCallback onSelect;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AlertaMantenimientoEntity a = alerta;
    return Material(
      color: seleccionada ? AppColors.primarySurface : Colors.white,
      child: InkWell(
        onTap: onSelect,
        onDoubleTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.only(left: 32, right: 12),
          child: Row(
            children: <Widget>[
              Checkbox(
                value: marcada,
                visualDensity: VisualDensity.compact,
                activeColor: AppColors.primary,
                onChanged: (bool? v) => onMarcar(v ?? false),
              ),
              SizedBox(
                width: 90,
                child: GestionDotLabel(label: a.severidad.displayName, color: severidadAlertaColor(a.severidad)),
              ),
              SizedBox(
                width: 190,
                child: Text(a.tipo.displayName, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
              ),
              Expanded(
                child: Text(
                  a.detalle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.gray900),
                ),
              ),
              SizedBox(
                width: 110,
                child: Text(a.diasTexto, style: const TextStyle(fontSize: 12, color: AppColors.gray500)),
              ),
              SizedBox(
                width: 90,
                child: GestionDotLabel(label: a.estado.displayName, color: estadoAlertaColor(a.estado)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
