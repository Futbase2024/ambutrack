import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_leyenda.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Celda de un día del calendario de cobertura
class CalendarioDiaCell extends StatelessWidget {
  const CalendarioDiaCell({
    required this.dia,
    required this.fecha,
    required this.modo,
    required this.dotacionVista,
    required this.seleccionado,
    required this.esHoy,
    required this.pasado,
    super.key,
  });

  final CoberturaDia? dia;
  final DateTime fecha;
  final ModoCobertura modo;
  final String? dotacionVista;
  final bool seleccionado;
  final bool esHoy;
  final bool pasado;

  CoberturaCelda get _celda {
    final CoberturaDia? d = dia;
    if (d == null) {
      return CoberturaCelda.vacia;
    }
    return dotacionVista == null ? d.total : d.dotacion(dotacionVista!);
  }

  @override
  Widget build(BuildContext context) {
    final CoberturaCelda celda = _celda;
    final NivelCobertura nivel = celda.nivel(diaPlanificado: dia?.planificado ?? false);
    final Color color = CoberturaEstilos.color(nivel);
    return Opacity(
      opacity: pasado && !seleccionado ? 0.6 : 1,
      child: Tooltip(
        message: _tooltip(celda),
        waitDuration: const Duration(milliseconds: 400),
        child: Material(
          color: CoberturaEstilos.fondo(nivel),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            side: seleccionado
                ? const BorderSide(color: AppColors.primary, width: 2)
                : BorderSide(color: color.withValues(alpha: nivel == NivelCobertura.sinPlanificar ? 1 : 0.35)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            onTap: () => context.read<CoberturaBloc>().add(CoberturaSeleccionCambiada(fecha: fecha)),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.spacingSmall),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints c) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _CeldaCabecera(fecha: fecha, esHoy: esHoy, dia: dia),
                    Expanded(
                      child: _CeldaAjustada(
                        child: modo == ModoCobertura.franjas && dotacionVista == null && dia != null
                            ? _CeldaFranjas(dia: dia!, compacta: c.maxHeight < 90)
                            : _CeldaGlobal(celda: celda, nivel: nivel, mostrarBarra: c.maxHeight >= 80),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _tooltip(CoberturaCelda celda) {
    final CoberturaDia? d = dia;
    if (d == null || celda.requerido == 0) {
      return '${CoberturaEstilos.fechaLarga(fecha)}\nSin puestos requeridos';
    }
    final List<String> lineas = <String>[
      CoberturaEstilos.fechaLarga(fecha),
      'Cobertura: ${celda.programado}/${celda.requerido} (${celda.porcentaje}%)',
      if (celda.faltan > 0) 'Faltan ${celda.faltan} puestos',
      for (final TipoTurno f in kFranjasPrincipales)
        if (d.franja(f).requerido > 0) '${f.nombre}: ${d.franja(f).programado}/${d.franja(f).requerido}',
      if (d.ausencias.isNotEmpty) 'Ausentes: ${d.ausencias.length}',
      if (d.festivo != null) 'Festivo: ${d.festivo}',
    ];
    return lineas.join('\n');
  }
}

/// Alinea el contenido abajo y lo reduce si no cabe en el alto disponible
/// (con 5-6 semanas por mes las celdas pueden quedar muy bajas)
class _CeldaAjustada extends StatelessWidget {
  const _CeldaAjustada({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.bottomCenter,
        child: SizedBox(width: c.maxWidth, child: child),
      ),
    );
  }
}

class _CeldaCabecera extends StatelessWidget {
  const _CeldaCabecera({required this.fecha, required this.esHoy, required this.dia});

  final DateTime fecha;
  final bool esHoy;
  final CoberturaDia? dia;

  @override
  Widget build(BuildContext context) {
    final int sinDotacion = dia?.turnosSinDotacion.length ?? 0;
    return Row(
      children: <Widget>[
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: esHoy ? const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle) : null,
          child: Text(
            '${fecha.day}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: esHoy ? Colors.white : AppColors.gray800,
            ),
          ),
        ),
        const Spacer(),
        if (dia?.festivo != null)
          const Icon(Icons.celebration_outlined, size: 14, color: AppColors.turnoMorado),
        if (sinDotacion > 0) ...<Widget>[
          const SizedBox(width: 2),
          const Icon(Icons.link_off, size: 13, color: AppColors.warning),
          Text('$sinDotacion', style: const TextStyle(fontSize: 11, color: AppColors.warning)),
        ],
      ],
    );
  }
}

/// Porcentaje grande + fracción + barra
class _CeldaGlobal extends StatelessWidget {
  const _CeldaGlobal({required this.celda, required this.nivel, required this.mostrarBarra});

  final CoberturaCelda celda;
  final NivelCobertura nivel;
  final bool mostrarBarra;

  @override
  Widget build(BuildContext context) {
    if (nivel == NivelCobertura.sinNecesidad) {
      return const Text('—', textAlign: TextAlign.center, style: TextStyle(color: AppColors.gray400));
    }
    if (nivel == NivelCobertura.sinPlanificar) {
      return Text(
        'Sin planificar\n0/${celda.requerido}',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11, color: AppColors.gray500, fontStyle: FontStyle.italic, height: 1.3),
      );
    }
    final Color texto = CoberturaEstilos.texto(nivel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${celda.porcentaje}%',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: texto, height: 1.1),
          ),
        ),
        Text(
          '${celda.programado}/${celda.requerido}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: texto),
        ),
        if (mostrarBarra) ...<Widget>[
          const SizedBox(height: 4),
          CoberturaBarra(celda: celda, alto: 4),
        ],
      ],
    );
  }
}

/// Mini barras por franja (M/T/N)
class _CeldaFranjas extends StatelessWidget {
  const _CeldaFranjas({required this.dia, required this.compacta});

  final CoberturaDia dia;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final List<TipoTurno> franjas =
        kFranjasPrincipales.where((TipoTurno f) => dia.franja(f).requerido > 0).toList();
    if (franjas.isEmpty) {
      return const Text('—', textAlign: TextAlign.center, style: TextStyle(color: AppColors.gray400));
    }
    return Column(
      children: <Widget>[
        for (final TipoTurno f in franjas)
          Padding(
            padding: EdgeInsets.only(top: compacta ? 1 : 3),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 12,
                  child: Text(
                    CoberturaEstilos.letraFranja(f),
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.gray600),
                  ),
                ),
                Expanded(child: CoberturaBarra(celda: dia.franja(f), diaPlanificado: dia.planificado, alto: 5)),
                if (!compacta) ...<Widget>[
                  const SizedBox(width: 4),
                  Text(
                    '${dia.franja(f).programado}/${dia.franja(f).requerido}',
                    style: const TextStyle(fontSize: 10, color: AppColors.gray600),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
