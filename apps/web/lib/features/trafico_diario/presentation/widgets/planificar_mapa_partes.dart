import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Piezas de la vista Mapa de la planificación: color por estado, marcador, ficha y filtros

/// Qué traslados se pintan en el mapa
enum FiltroMapa {
  pendientes('Pendientes'),
  sinAsignar('Sin asignar'),
  asignados('Asignados'),
  enCurso('En curso'),
  todos('Todos');

  const FiltroMapa(this.label);
  final String label;

  bool incluye(TrasladoEntity t) {
    final GrupoPlanificacion g = GrupoPlanificacion.of(t);
    switch (this) {
      case FiltroMapa.pendientes:
        return g == GrupoPlanificacion.sinAsignar || g == GrupoPlanificacion.asignados || g == GrupoPlanificacion.enCurso;
      case FiltroMapa.sinAsignar:
        return g == GrupoPlanificacion.sinAsignar;
      case FiltroMapa.asignados:
        return g == GrupoPlanificacion.asignados;
      case FiltroMapa.enCurso:
        return g == GrupoPlanificacion.enCurso;
      case FiltroMapa.todos:
        return g != GrupoPlanificacion.cancelados;
    }
  }
}

/// Color del marcador: urgente sin conductor en rojo, sin asignar naranja, asignado azul, en curso verde
Color colorTrasladoMapa(TrasladoEntity t, PlanificacionAnalisis analisis) {
  switch (GrupoPlanificacion.of(t)) {
    case GrupoPlanificacion.sinAsignar:
      return analisis.urgentes.contains(t.id) ? AppColors.error : AppColors.warning;
    case GrupoPlanificacion.asignados:
      return AppColors.primary;
    case GrupoPlanificacion.enCurso:
      return AppColors.success;
    case GrupoPlanificacion.finalizados:
    case GrupoPlanificacion.cancelados:
      return AppColors.gray400;
  }
}

/// Texto a geocodificar: dirección del paciente o nombre del centro, más la localidad
String lugarTrasladoMapa(PlanificarTrasladoValores v, TrasladoEntity t, {required bool origen}) {
  final bool domicilio = (origen ? t.tipoOrigen : t.tipoDestino) == 'domicilio_paciente';
  final String nombre = domicilio
      ? (origen ? v.domicilioOrigen(t) : v.domicilioDestino(t))
      : (origen ? v.origen(t) : v.destino(t));
  final String localidad = origen ? v.localidadOrigen(t) : v.localidadDestino(t);
  final String base = nombre.isEmpty ? ((origen ? t.origen : t.destino) ?? '') : nombre;
  return localidad.isEmpty ? base : '$base, $localidad';
}

/// Hora programada en formato HH:mm
String horaTrasladoMapa(TrasladoEntity t) {
  final DateTime? h = t.horaProgramada?.toLocal();
  return h == null ? '--:--' : DateFormat('HH:mm').format(h);
}

/// Marcador de origen: hora del traslado sobre un globo del color del estado
class MarcadorTrasladoMapa extends StatelessWidget {
  const MarcadorTrasladoMapa({required this.traslado, required this.color, required this.seleccionado, super.key});

  final TrasladoEntity traslado;
  final Color color;
  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: seleccionado ? 3 : 2),
        boxShadow: <BoxShadow>[
          BoxShadow(color: AppColors.gray900.withValues(alpha: seleccionado ? 0.4 : 0.2), blurRadius: 6),
        ],
      ),
      child: Text(
        horaTrasladoMapa(traslado),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// Ficha flotante del traslado seleccionado
class FichaTrasladoMapa extends StatelessWidget {
  const FichaTrasladoMapa({
    required this.traslado,
    required this.valores,
    required this.color,
    required this.onDetalle,
    required this.onCerrar,
    super.key,
  });

  final TrasladoEntity traslado;
  final PlanificarTrasladoValores valores;
  final Color color;
  final VoidCallback onDetalle;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final String conductor = valores.conductor(t);
    return Container(
      width: 340,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.15), blurRadius: 12)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(horaTrasladoMapa(t), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  valores.paciente(t),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
              ),
              IconButton(onPressed: onCerrar, icon: const Icon(Icons.close, size: 18), visualDensity: VisualDensity.compact),
            ],
          ),
          _Linea(icon: Icons.trip_origin, texto: lugarTrasladoMapa(valores, t, origen: true)),
          _Linea(icon: Icons.place_outlined, texto: lugarTrasladoMapa(valores, t, origen: false)),
          _Linea(
            icon: Icons.person_outline,
            texto: conductor.isEmpty ? 'Sin conductor · mantén pulsado y arrastra al panel para asignar' : conductor,
            color: conductor.isEmpty ? AppColors.warning : AppColors.gray700,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onDetalle,
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Ver detalle'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.icon, required this.texto, this.color = AppColors.gray700});

  final IconData icon;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 15, color: AppColors.gray500),
          const SizedBox(width: 6),
          Expanded(child: Text(texto.isEmpty ? '—' : texto, style: TextStyle(fontSize: 12.5, color: color))),
        ],
      ),
    );
  }
}

/// Barra superior: filtros por estado, progreso de ubicación y leyenda
class BarraMapa extends StatelessWidget {
  const BarraMapa({
    required this.filtro,
    required this.onFiltro,
    required this.ubicados,
    required this.total,
    required this.sinUbicar,
    this.marcados = 0,
    super.key,
  });

  final FiltroMapa filtro;
  final ValueChanged<FiltroMapa> onFiltro;
  final int ubicados;
  final int total;
  final int sinUbicar;

  /// > 0 = el mapa muestra solo los marcados en la tabla
  final int marcados;

  @override
  Widget build(BuildContext context) {
    final bool ubicando = ubicados + sinUbicar < total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          for (final FiltroMapa f in FiltroMapa.values)
            ChoiceChip(
              label: Text(f.label, style: const TextStyle(fontSize: 12)),
              selected: filtro == f,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => onFiltro(f),
              selectedColor: AppColors.primary.withValues(alpha: 0.12),
            ),
          const SizedBox(width: 6),
          if (marcados > 0)
            Text(
              'Solo $marcados marcado${marcados == 1 ? '' : 's'} en la tabla',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          if (ubicando) ...<Widget>[
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
            Text('Ubicando ${ubicados + sinUbicar}/$total', style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
          ] else if (sinUbicar > 0)
            Text(
              '$sinUbicar sin ubicar (dirección no encontrada)',
              style: const TextStyle(fontSize: 12, color: AppColors.warning),
            ),
          const _Leyenda(),
        ],
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _Punto(color: AppColors.error, texto: 'Urgente'),
        _Punto(color: AppColors.warning, texto: 'Sin asignar'),
        _Punto(color: AppColors.primary, texto: 'Asignado'),
        _Punto(color: AppColors.success, texto: 'En curso'),
      ],
    );
  }
}

class _Punto extends StatelessWidget {
  const _Punto({required this.color, required this.texto});

  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(texto, style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
        ],
      ),
    );
  }
}
