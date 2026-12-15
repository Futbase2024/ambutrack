import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_secciones.dart';
import 'package:material_ui/material_ui.dart';

/// Horas semanales de referencia para avisar de sobrecarga
const double kHorasSemanaReferencia = 40;

/// Contenedor blanco con título para los paneles laterales
class DisponibilidadPanel extends StatelessWidget {
  const DisponibilidadPanel({required this.titulo, required this.icono, required this.child, super.key});

  final String titulo;
  final IconData icono;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.padding, AppSizes.paddingMedium, AppSizes.padding, 0),
            child: Row(
              children: <Widget>[
                Icon(icono, size: 18, color: AppColors.primary),
                const SizedBox(width: AppSizes.spacingSmall),
                Text(
                  titulo,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Candidatos para cubrir la celda seleccionada en la matriz
class DisponibilidadCandidatosPanel extends StatelessWidget {
  const DisponibilidadCandidatosPanel({required this.state, required this.periodo, super.key});

  final CoberturaState state;
  final CoberturaPeriodo periodo;

  @override
  Widget build(BuildContext context) {
    final CoberturaDia? dia = state.diaSeleccionado;
    if (dia == null) {
      return const DisponibilidadPanel(
        titulo: 'Personal disponible',
        icono: Icons.person_search_outlined,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(AppSizes.paddingXl),
            child: Text(
              'Haz clic en una celda para ver quién está libre ese día y asignarle el turno.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.gray500, height: 1.4),
            ),
          ),
        ),
      );
    }
    final CoberturaDotacionDia? sel = _dotacionSeleccionada(dia);
    final CoberturaCelda celda = sel?.celda ?? dia.total;
    return DisponibilidadPanel(
      titulo: 'Personal disponible',
      icono: Icons.person_search_outlined,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSizes.padding, AppSizes.spacingSmall, AppSizes.padding, AppSizes.padding),
        children: <Widget>[
          Text(
            '${CoberturaEstilos.fechaLarga(dia.fecha)} · ${sel?.dotacion.nombre ?? 'Todas las dotaciones'}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray800),
          ),
          const SizedBox(height: 4),
          Text(
            celda.faltan > 0 ? 'Faltan ${celda.faltan} de ${celda.requerido} puestos' : 'Cubierto',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: celda.faltan > 0 ? AppColors.error : AppColors.success,
            ),
          ),
          const CoberturaSeccionTitulo('Libres (★ misma dotación/base)'),
          CoberturaCandidatos(periodo: periodo, fecha: dia.fecha, dotacion: sel?.dotacion, maximo: 8),
          CoberturaSeccionTitulo('Ausentes (${dia.ausencias.length})'),
          CoberturaAusentes(ausencias: dia.ausencias, personal: periodo.personal),
        ],
      ),
    );
  }

  CoberturaDotacionDia? _dotacionSeleccionada(CoberturaDia dia) {
    final String? id = state.dotacionSeleccionada;
    if (id == null) {
      return null;
    }
    for (final CoberturaDotacionDia d in dia.dotaciones) {
      if (d.dotacion.id == id) {
        return d;
      }
    }
    return null;
  }
}

/// Horas planificadas por persona en la semana
class DisponibilidadCargaPanel extends StatelessWidget {
  const DisponibilidadCargaPanel({required this.periodo, super.key});

  final CoberturaPeriodo periodo;

  @override
  Widget build(BuildContext context) {
    final List<CargaPersonal> cargas = periodo.cargas;
    return DisponibilidadPanel(
      titulo: 'Carga del personal',
      icono: Icons.stacked_bar_chart,
      child: cargas.isEmpty
          ? const Center(child: Text('Sin personal', style: TextStyle(color: AppColors.gray500)))
          : ListView.builder(
              padding: const EdgeInsets.all(AppSizes.paddingMedium),
              itemCount: cargas.length,
              itemBuilder: (BuildContext context, int i) => _CargaFila(carga: cargas[i]),
            ),
    );
  }
}

class _CargaFila extends StatelessWidget {
  const _CargaFila({required this.carga});

  final CargaPersonal carga;

  @override
  Widget build(BuildContext context) {
    final bool exceso = carga.horas > kHorasSemanaReferencia;
    final bool libre = carga.turnos == 0;
    final Color color = exceso ? AppColors.error : (libre ? AppColors.gray300 : AppColors.primary);
    return Tooltip(
      message: '${carga.turnos} turnos · ${CoberturaEstilos.horas(carga.horas)}'
          '${exceso ? ' (supera ${kHorasSemanaReferencia.round()} h)' : ''}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Text(
                carga.personal.nombreCompleto.toUpperCase(),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: libre ? AppColors.gray500 : AppColors.gray800),
              ),
            ),
            const SizedBox(width: AppSizes.spacingSmall),
            Expanded(
              flex: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (carga.horas / kHorasSemanaReferencia).clamp(0, 1).toDouble(),
                  minHeight: 8,
                  color: color,
                  backgroundColor: AppColors.gray100,
                ),
              ),
            ),
            SizedBox(
              width: 48,
              child: Text(
                libre ? 'libre' : CoberturaEstilos.horas(carga.horas),
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
