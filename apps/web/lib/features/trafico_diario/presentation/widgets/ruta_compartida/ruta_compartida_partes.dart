import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter/material.dart';

/// Cabecera: título y, si se puede elegir, el vehículo de la ruta
class RutaCompartidaCabecera extends StatelessWidget {
  const RutaCompartidaCabecera({
    required this.titulo,
    required this.recursos,
    required this.recurso,
    required this.onRecurso,
    required this.onCerrar,
    super.key,
  });

  final String titulo;

  /// Vehículos en turno para elegir (vacío = vehículo fijo)
  final List<RecursoTurno> recursos;
  final RecursoTurno? recurso;
  final ValueChanged<RecursoTurno?>? onRecurso;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<RecursoTurno?>? onRecurso = this.onRecurso;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
      child: Row(
        children: <Widget>[
          const Icon(Icons.alt_route, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ruta compartida · $titulo',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
          ),
          if (recursos.isNotEmpty)
            AppSearchableDropdown<String>(
              width: 320,
              value: recurso?.idConductor,
              hint: 'Vehículo (plazas por defecto)',
              prefixIcon: Icons.local_shipping_outlined,
              enabled: onRecurso != null,
              items: <AppSearchableDropdownItem<String>>[
                for (final RecursoTurno r in recursos)
                  AppSearchableDropdownItem<String>(value: r.idConductor, label: '${r.matricula} · ${r.nombreConductor}'),
              ],
              onChanged: onRecurso == null
                  ? null
                  : (String? id) => onRecurso(recursos.where((RecursoTurno r) => r.idConductor == id).firstOrNull),
            ),
          IconButton(tooltip: 'Cerrar', onPressed: onCerrar, icon: const Icon(Icons.close)),
        ],
      ),
    );
  }
}

/// Avisos del cálculo (retrasos, esperas, sin ubicar…)
class RutaCompartidaAvisos extends StatelessWidget {
  const RutaCompartidaAvisos({required this.avisos, super.key});

  final List<String> avisos;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final String a in avisos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(Icons.warning_amber_rounded, size: 15, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Expanded(child: Text(a, style: const TextStyle(fontSize: 12, color: AppColors.gray800))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Mensaje centrado (error o sin paradas)
class RutaCompartidaMensaje extends StatelessWidget {
  const RutaCompartidaMensaje({required this.icono, required this.color, required this.texto, super.key});

  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icono, size: 48, color: color),
            const SizedBox(height: 12),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.gray700)),
          ],
        ),
      ),
    );
  }
}

/// Pie: volver a calcular (orden óptimo) y aplicar
class RutaCompartidaPie extends StatelessWidget {
  const RutaCompartidaPie({
    required this.guardando,
    required this.asignar,
    required this.onRecalcular,
    required this.onAplicar,
    super.key,
  });

  final bool guardando;

  /// true = al aplicar también se asignan los traslados al vehículo elegido
  final bool asignar;
  final VoidCallback? onRecalcular;
  final VoidCallback? onAplicar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: <Widget>[
          OutlinedButton.icon(
            onPressed: onRecalcular,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Orden óptimo'),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Arrastra las paradas para cambiar el orden a mano.',
              style: TextStyle(fontSize: 12, color: AppColors.gray500),
            ),
          ),
          FilledButton.icon(
            onPressed: onAplicar,
            icon: guardando
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save, size: 18),
            label: Text(asignar ? 'Aplicar y asignar' : 'Aplicar orden'),
          ),
        ],
      ),
    );
  }
}
