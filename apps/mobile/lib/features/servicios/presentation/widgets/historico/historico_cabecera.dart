import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'historico_filtro.dart';

/// Cabecera fija del histórico: atrás + título, buscador y chips de filtro
class HistoricoCabecera extends StatelessWidget {
  const HistoricoCabecera({
    super.key,
    required this.busqueda,
    required this.desde,
    required this.hasta,
    required this.esMesAnterior,
    required this.soloIncidencias,
    required this.onElegirRango,
    required this.onMesAnterior,
    required this.onIncidencias,
  });

  final TextEditingController busqueda;
  final DateTime desde;
  final DateTime hasta;
  final bool esMesAnterior;
  final bool soloIncidencias;
  final VoidCallback onElegirRango;
  final VoidCallback onMesAnterior;
  final VoidCallback onIncidencias;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                    tooltip: 'Volver a Mis servicios',
                    iconSize: 24,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                  const SizedBox(width: 4),
                  Text('Histórico de servicios', style: AppTextStyles.title.copyWith(letterSpacing: -0.2)),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _Buscador(controller: busqueda),
              ),
              const SizedBox(height: 8),
              _FilaChips(
                desde: desde,
                hasta: hasta,
                esMesAnterior: esMesAnterior,
                soloIncidencias: soloIncidencias,
                onElegirRango: onElegirRango,
                onMesAnterior: onMesAnterior,
                onIncidencias: onIncidencias,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chips: rango elegido, mes anterior y "Con incidencia"
class _FilaChips extends StatelessWidget {
  const _FilaChips({
    required this.desde,
    required this.hasta,
    required this.esMesAnterior,
    required this.soloIncidencias,
    required this.onElegirRango,
    required this.onMesAnterior,
    required this.onIncidencias,
  });

  final DateTime desde;
  final DateTime hasta;
  final bool esMesAnterior;
  final bool soloIncidencias;
  final VoidCallback onElegirRango;
  final VoidCallback onMesAnterior;
  final VoidCallback onIncidencias;

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = DateTime.now();
    final DateTime mesPasado = DateTime(hoy.year, hoy.month - 1);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(left: 8),
      child: Row(
        children: <Widget>[
          _ChipFiltro(
            label: HistoricoFiltro.etiquetaRango(desde, hasta),
            icono: Icons.date_range,
            activo: !esMesAnterior,
            onTap: onElegirRango,
          ),
          const SizedBox(width: 8),
          _ChipFiltro(
            label: HistoricoFiltro.nombreMes(mesPasado),
            activo: esMesAnterior,
            onTap: onMesAnterior,
          ),
          const SizedBox(width: 8),
          _ChipFiltro(label: 'Con incidencia', activo: soloIncidencias, onTap: onIncidencias),
        ],
      ),
    );
  }
}

/// Campo "Buscar por paciente..." con botón para limpiar
class _Buscador extends StatelessWidget {
  const _Buscador({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.outline),
    );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (BuildContext context, TextEditingValue valor, _) => TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        textCapitalization: TextCapitalization.characters,
        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400),
        decoration: InputDecoration(
          hintText: 'Buscar por paciente...',
          hintStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.onSurfaceMuted),
          suffixIcon: valor.text.isEmpty
              ? null
              : IconButton(
                  onPressed: controller.clear,
                  icon: const Icon(Icons.close, size: 20, color: AppColors.onSurfaceMuted),
                  tooltip: 'Borrar búsqueda',
                ),
          filled: true,
          fillColor: AppColors.surface,
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: borde,
          enabledBorder: borde,
          focusedBorder: borde.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 2)),
        ),
      ),
    );
  }
}

/// Chip pill: activo en azul suave, inactivo con borde
class _ChipFiltro extends StatelessWidget {
  const _ChipFiltro({required this.label, required this.activo, required this.onTap, this.icono});

  final String label;
  final bool activo;
  final VoidCallback onTap;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final Color color = activo ? AppColors.primary : AppColors.onSurface;
    return Semantics(
      button: true,
      selected: activo,
      child: Material(
        color: activo ? AppColors.primarySoft : AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: activo ? AppColors.primarySoft : AppColors.outline)),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icono != null) ...<Widget>[
                  Icon(icono, size: 16, color: color),
                  const SizedBox(width: 6),
                ],
                Text(label, style: AppTextStyles.caption.copyWith(fontSize: 13, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
