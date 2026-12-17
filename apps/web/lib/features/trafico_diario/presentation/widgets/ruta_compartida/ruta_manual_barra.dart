import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:flutter/material.dart';

/// Máximo de traslados en una ruta hecha a mano desde el mapa
const int maxTrasladosRutaManual = 4;

/// Traslados elegidos para la ruta, en el orden en que se pulsaron
class SeleccionRutaManual {
  bool activa = false;
  final List<String> _ids = <String>[];

  /// Posición 1…4 del traslado en la selección (null = no elegido)
  int? numero(String id) => _ids.contains(id) ? _ids.indexOf(id) + 1 : null;

  /// Lo añade si cabe o lo quita si ya estaba
  void alternar(String id) {
    if (!_ids.remove(id) && _ids.length < maxTrasladosRutaManual) {
      _ids.add(id);
    }
  }

  /// Activa el modo ruta; con [marcados] (≤ 4) empieza ya con los que se pueden juntar
  void empezar(List<TrasladoEntity>? marcados) {
    activa = true;
    if (marcados == null || marcados.length > maxTrasladosRutaManual) {
      return;
    }
    final List<TrasladoEntity> orden = marcados.where(CalculoRutaCompartida.sinEmpezar).toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) =>
          (a.horaProgramada ?? DateTime(0)).compareTo(b.horaProgramada ?? DateTime(0)));
    _ids
      ..clear()
      ..addAll(orden.map((TrasladoEntity t) => t.id));
  }

  /// Activa el modo ruta con unos traslados concretos (p. ej. una sugerencia)
  void empezarCon(List<String> ids) {
    activa = true;
    _ids
      ..clear()
      ..addAll(ids.take(maxTrasladosRutaManual));
  }

  void salir() {
    activa = false;
    _ids.clear();
  }

  /// Los que ya no se ven (cambio de día o de filtros) salen de la ruta
  void conservar(Set<String> visibles) => _ids.removeWhere((String id) => !visibles.contains(id));

  List<TrasladoEntity> elegidos(List<TrasladoEntity> todos) => <TrasladoEntity>[
    for (final String id in _ids) ...todos.where((TrasladoEntity t) => t.id == id),
  ];
}

/// Botón del mapa para empezar a elegir traslados de una ruta
class BotonCrearRuta extends StatelessWidget {
  const BotonCrearRuta({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.alt_route, size: 18),
      label: const Text('Crear ruta'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

/// Panel de la ruta en construcción: traslados elegidos (1…4), calcular, asignar y cancelar
class BarraRutaManual extends StatelessWidget {
  const BarraRutaManual({
    required this.elegidos,
    required this.nombre,
    required this.onQuitar,
    required this.onCalcular,
    required this.onCancelar,
    super.key,
  });

  final List<TrasladoEntity> elegidos;
  final String Function(TrasladoEntity t) nombre;
  final ValueChanged<TrasladoEntity> onQuitar;
  final VoidCallback onCalcular;
  final VoidCallback onCancelar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.15), blurRadius: 10)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Titulo(total: elegidos.length, onCancelar: onCancelar),
          const SizedBox(height: 8),
          if (elegidos.isEmpty)
            const Text(
              'Pulsa en el mapa los traslados que quieras juntar (hasta $maxTrasladosRutaManual).',
              style: TextStyle(fontSize: 12.5, color: AppColors.gray600),
            )
          else
            for (int i = 0; i < elegidos.length; i++)
              _FilaElegido(
                numero: i + 1,
                traslado: elegidos[i],
                nombre: nombre(elegidos[i]),
                onQuitar: () => onQuitar(elegidos[i]),
              ),
          const SizedBox(height: 10),
          _Acciones(elegidos: elegidos, onCalcular: onCalcular),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.total, required this.onCancelar});

  final int total;
  final VoidCallback onCancelar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.alt_route, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Nueva ruta · $total/$maxTrasladosRutaManual',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
        ),
        IconButton(
          tooltip: 'Cancelar ruta',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.close, size: 18, color: AppColors.gray600),
          onPressed: onCancelar,
        ),
      ],
    );
  }
}

class _FilaElegido extends StatelessWidget {
  const _FilaElegido({required this.numero, required this.traslado, required this.nombre, required this.onQuitar});

  final int numero;
  final TrasladoEntity traslado;
  final String nombre;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 10,
            backgroundColor: AppColors.primary,
            child: Text(
              '$numero',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            horaTrasladoMapa(traslado),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray800),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              nombre,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
            ),
          ),
          InkWell(
            onTap: onQuitar,
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.remove_circle_outline, size: 16, color: AppColors.gray500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calcular la ruta y, mantener pulsado el asa, arrastrar todos al panel para asignarlos juntos
class _Acciones extends StatelessWidget {
  const _Acciones({required this.elegidos, required this.onCalcular});

  final List<TrasladoEntity> elegidos;
  final VoidCallback onCalcular;

  @override
  Widget build(BuildContext context) {
    final int n = elegidos.length;
    final Widget asa = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.drag_indicator, size: 18, color: AppColors.primary),
          Text('Asignar $n', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary)),
        ],
      ),
    );
    return Row(
      children: <Widget>[
        if (n > 0)
          Tooltip(
            message: 'Mantén pulsado y arrastra al panel de vehículos para asignar los $n juntos',
            child: LongPressDraggable<TrasladosArrastrados>(
              data: TrasladosArrastrados(<String>[for (final TrasladoEntity t in elegidos) t.id]),
              feedback: Material(color: Colors.transparent, child: asa),
              childWhenDragging: Opacity(opacity: 0.4, child: asa),
              child: MouseRegion(cursor: SystemMouseCursors.grab, child: asa),
            ),
          ),
        const Spacer(),
        FilledButton.icon(
          onPressed: n == 0 ? null : onCalcular,
          icon: const Icon(Icons.route, size: 18),
          label: const Text('Calcular ruta'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}
