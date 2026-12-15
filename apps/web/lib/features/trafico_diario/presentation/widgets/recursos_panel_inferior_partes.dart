import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/widgets/common/traslado_gestion_helpers.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslados_cells.dart';
import 'package:material_ui/material_ui.dart';

/// Franja de título de cada mitad del panel inferior (26 px)
class PanelInferiorTitulo extends StatelessWidget {
  const PanelInferiorTitulo({required this.titulo, this.accion, super.key});

  final String titulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.only(left: 10, right: 2),
      color: AppColors.primarySurface,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: AppColors.primary,
              ),
            ),
          ),
          ?accion,
        ],
      ),
    );
  }
}

/// Títulos de columna: (texto, flex, ancho fijo)
class PanelInferiorCabecera extends StatelessWidget {
  const PanelInferiorCabecera({required this.columnas, super.key});

  final List<(String, int?, double?)> columnas;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: const BoxDecoration(
        color: AppColors.tableHeaderBg,
        border: Border(bottom: BorderSide(color: AppColors.gray300)),
      ),
      child: Row(
        children: <Widget>[
          for (final (String texto, int? flex, double? ancho) in columnas)
            if (ancho != null)
              SizedBox(width: ancho, child: _TituloColumna(texto))
            else
              Expanded(flex: flex ?? 1, child: _TituloColumna(texto)),
        ],
      ),
    );
  }
}

class _TituloColumna extends StatelessWidget {
  const _TituloColumna(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.tableHeaderText),
    );
  }
}

/// Turno del conductor en miniatura: franja del turno, una marca por
/// traslado y la hora actual (rojo)
class BarraOcupacion extends StatelessWidget {
  const BarraOcupacion({required this.recurso, required this.traslados, required this.ahora, super.key});

  final RecursoTurno recurso;
  final List<TrasladoEntity> traslados;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final DateTime? inicio = recurso.inicio;
    final DateTime? fin = recurso.fin;
    if (inicio == null || fin == null || !fin.isAfter(inicio)) {
      return const SizedBox.shrink();
    }
    final double total = fin.difference(inicio).inMinutes.toDouble();
    double pos(DateTime d) => (d.difference(inicio).inMinutes / total).clamp(0, 1).toDouble();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double w = c.maxWidth;
        return Center(
          child: SizedBox(
            height: 12,
            width: w,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                for (final TrasladoEntity t in traslados)
                  if (t.horaProgramada != null)
                    Positioned(
                      left: (pos(t.horaProgramada!.toLocal()) * w - 2).clamp(0, w - 4).toDouble(),
                      top: 0,
                      bottom: 0,
                      width: 4,
                      child: ColoredBox(color: TrasladoGestion.estadoColor(t.estado)),
                    ),
                if (ahora.isAfter(inicio) && ahora.isBefore(fin))
                  Positioned(
                    left: pos(ahora) * w,
                    top: 0,
                    bottom: 0,
                    width: 1.5,
                    child: const ColoredBox(color: AppColors.emergency),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Traslados del vehículo seleccionado (mitad derecha del panel inferior)
class OcupacionRecurso extends StatelessWidget {
  const OcupacionRecurso({
    required this.recurso,
    required this.traslados,
    required this.paciente,
    required this.recorrido,
    required this.onAbrirJornada,
    required this.onDetalle,
    super.key,
  });

  final RecursoTurno recurso;
  final List<TrasladoEntity> traslados;
  final String Function(TrasladoEntity t) paciente;
  final String Function(TrasladoEntity t) recorrido;
  final VoidCallback onAbrirJornada;
  final ValueChanged<TrasladoEntity> onDetalle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PanelInferiorTitulo(
          titulo: 'OCUPACIÓN · ${recurso.matricula} · ${recurso.nombreConductor.toUpperCase()}',
          accion: TextButton.icon(
            onPressed: onAbrirJornada,
            icon: const Icon(Icons.badge_outlined, size: 15),
            label: const Text('Ver jornada'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const PanelInferiorCabecera(
          columnas: <(String, int?, double?)>[
            ('HORA', null, 46),
            ('I/V', null, 30),
            ('PACIENTE', 3, null),
            ('RECORRIDO', 4, null),
            ('ESTADO', null, 104),
          ],
        ),
        Expanded(
          child: traslados.isEmpty
              ? const Center(
                  child: Text('Sin traslados asignados', style: TextStyle(fontSize: 12, color: AppColors.gray500)),
                )
              : ListView.builder(
                  itemExtent: 24,
                  itemCount: traslados.length,
                  itemBuilder: (BuildContext context, int i) => _FilaOcupacion(
                    traslado: traslados[i],
                    paciente: paciente(traslados[i]),
                    recorrido: recorrido(traslados[i]),
                    onDetalle: () => onDetalle(traslados[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _FilaOcupacion extends StatelessWidget {
  const _FilaOcupacion({
    required this.traslado,
    required this.paciente,
    required this.recorrido,
    required this.onDetalle,
  });

  final TrasladoEntity traslado;
  final String paciente;
  final String recorrido;
  final VoidCallback onDetalle;

  @override
  Widget build(BuildContext context) {
    final bool ida = (traslado.tipoTraslado ?? '').toUpperCase() == 'IDA';
    return InkWell(
      onDoubleTap: onDetalle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.gray200, width: 0.5)),
        ),
        child: DefaultTextStyle(
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: AppColors.gray900),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 46,
                child: Text(
                  horaPlanificacion(traslado.horaProgramada),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
              SizedBox(
                width: 30,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    ida ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                    size: 14,
                    color: ida ? AppColors.success : AppColors.error,
                  ),
                ),
              ),
              Expanded(flex: 3, child: Text(paciente, style: const TextStyle(fontWeight: FontWeight.w600))),
              Expanded(flex: 4, child: Text(recorrido)),
              SizedBox(width: 104, child: TrasladoEstadoDot(estado: traslado.estado)),
            ],
          ),
        ),
      ),
    );
  }
}
