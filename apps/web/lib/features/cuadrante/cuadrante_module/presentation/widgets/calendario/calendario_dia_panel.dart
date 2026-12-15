import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_leyenda.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_secciones.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_tabla_acciones.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Panel lateral con el detalle de cobertura de un día
class CalendarioDiaPanel extends StatelessWidget {
  const CalendarioDiaPanel({required this.dia, required this.periodo, super.key});

  final CoberturaDia dia;
  final CoberturaPeriodo periodo;

  @override
  Widget build(BuildContext context) {
    final List<CoberturaDotacionDia> conHueco =
        dia.dotaciones.where((CoberturaDotacionDia d) => d.celda.faltan > 0).toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _PanelCabecera(dia: dia),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSizes.padding, 0, AppSizes.padding, AppSizes.padding),
              children: <Widget>[
                const CoberturaSeccionTitulo('Por franja'),
                for (final TipoTurno f in kFranjasPrincipales)
                  if (dia.franja(f).requerido > 0)
                    CoberturaFila(
                      etiqueta: f.nombre,
                      celda: dia.franja(f),
                      icono: CoberturaEstilos.iconoFranja(f),
                      diaPlanificado: dia.planificado,
                    ),
                const CoberturaSeccionTitulo('Por dotación'),
                if (dia.dotaciones.isEmpty)
                  const Text('Ninguna dotación aplica este día', style: TextStyle(color: AppColors.gray500)),
                for (final CoberturaDotacionDia d in dia.dotaciones)
                  CoberturaFila(
                    etiqueta: d.dotacion.nombre,
                    celda: d.celda,
                    icono: CoberturaEstilos.iconoFranja(d.franja),
                    diaPlanificado: dia.planificado,
                  ),
                if (conHueco.isNotEmpty) ...<Widget>[
                  CoberturaSeccionTitulo('Huecos (${dia.total.faltan})'),
                  for (final CoberturaDotacionDia d in conHueco) _HuecoFila(dotacionDia: d, fecha: dia.fecha),
                  const CoberturaSeccionTitulo('Personal libre'),
                  CoberturaCandidatos(
                    periodo: periodo,
                    fecha: dia.fecha,
                    dotacion: conHueco.first.dotacion,
                    maximo: 5,
                  ),
                ],
                if (dia.turnosSinDotacion.isNotEmpty) ...<Widget>[
                  CoberturaSeccionTitulo('Turnos sin dotación (${dia.turnosSinDotacion.length})'),
                  CoberturaSinDotacion(turnos: dia.turnosSinDotacion),
                ],
                CoberturaSeccionTitulo('Ausentes (${dia.ausencias.length})'),
                CoberturaAusentes(ausencias: dia.ausencias, personal: periodo.personal),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelCabecera extends StatelessWidget {
  const _PanelCabecera({required this.dia});

  final CoberturaDia dia;

  @override
  Widget build(BuildContext context) {
    final CoberturaCelda total = dia.total;
    final NivelCobertura nivel = dia.nivel;
    return Container(
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(
        color: CoberturaEstilos.fondo(nivel),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSizes.radius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  CoberturaEstilos.fechaLarga(dia.fecha),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
              ),
              IconButton(
                tooltip: 'Cerrar',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18, color: AppColors.gray500),
                onPressed: () => context.read<CoberturaBloc>().add(const CoberturaSeleccionCambiada()),
              ),
            ],
          ),
          if (dia.festivo != null)
            CoberturaChip(texto: dia.festivo!, color: AppColors.turnoMorado, icono: Icons.celebration_outlined),
          const SizedBox(height: AppSizes.spacingSmall),
          Row(
            children: <Widget>[
              Text(
                total.requerido == 0 ? 'Sin puestos' : '${total.programado}/${total.requerido} · ${total.porcentaje}%',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: CoberturaEstilos.texto(nivel)),
              ),
              const SizedBox(width: AppSizes.spacingSmall),
              Text(nivel.etiqueta, style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
            ],
          ),
          const SizedBox(height: 6),
          CoberturaBarra(celda: total, diaPlanificado: dia.planificado, alto: 8),
          const SizedBox(height: AppSizes.spacingSmall),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => CuadranteTablaAcciones.crearTurnoEnFecha(context, dia.fecha),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Nuevo turno este día'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HuecoFila extends StatelessWidget {
  const _HuecoFila({required this.dotacionDia, required this.fecha});

  final CoberturaDotacionDia dotacionDia;
  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    final int faltan = dotacionDia.celda.faltan;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${dotacionDia.dotacion.nombre} · ${dotacionDia.franja.nombre}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.gray800),
            ),
          ),
          Text(
            'faltan $faltan',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
