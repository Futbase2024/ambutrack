import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:material_ui/material_ui.dart';

/// Datos del traslado (o traslados) a asignar en formato clave/valor
class FichaAsignacion extends StatelessWidget {
  const FichaAsignacion({required this.objetivos, required this.valores, super.key});

  final List<TrasladoEntity> objetivos;
  final PlanificarTrasladoValores valores;

  bool _alguno(bool? Function(TrasladoEntity t) f) => objetivos.any((TrasladoEntity t) => f(t) ?? false);

  String get _requisitos {
    final List<String> r = <String>[
      if (_alguno((TrasladoEntity t) => t.requiereCamilla)) 'CAMILLA',
      if (_alguno((TrasladoEntity t) => t.requiereSillaRuedas)) 'SILLA DE RUEDAS',
      if (_alguno((TrasladoEntity t) => t.requiereAyuda)) 'AYUDA',
      if (_alguno((TrasladoEntity t) => t.requiereAcompanante)) 'ACOMPAÑANTE',
    ];
    return r.isEmpty ? '—' : r.join(' · ');
  }

  String _lugar(String nombre, String localidad) => localidad.isEmpty ? nombre : '$nombre ($localidad)';

  @override
  Widget build(BuildContext context) {
    final List<_Campo> campos = objetivos.length == 1 ? _unico(objetivos.first) : _varios();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.tableBorder),
      ),
      child: Wrap(spacing: 28, runSpacing: 10, children: campos),
    );
  }

  List<_Campo> _unico(TrasladoEntity t) {
    final DateTime? hora = t.horaProgramada?.toLocal();
    final int? faltan = hora?.difference(DateTime.now()).inMinutes;
    // Mismo criterio que la rejilla: sin conductor y a menos de 2 h (sin marcar días ya pasados)
    final bool urgente = t.idConductor == null && faltan != null && faltan < 120 && faltan > -12 * 60;
    final String paciente = valores.paciente(t);
    final int? min = t.duracionEstimadaMinutos;
    return <_Campo>[
      _Campo(
        etiqueta: 'HORA',
        valor: EvaluadorCandidatos.hhmm(hora),
        color: urgente ? AppColors.error : null,
        negrita: true,
      ),
      _Campo(
        etiqueta: 'TIPO',
        valor: valores.esIda(t) ? 'IDA' : 'VUELTA',
        color: valores.esIda(t) ? AppColors.success : AppColors.error,
      ),
      _Campo(etiqueta: 'PACIENTE', valor: paciente.isEmpty ? '—' : paciente, negrita: true),
      _Campo(etiqueta: 'ORIGEN', valor: _lugar(valores.origen(t), valores.localidadOrigen(t))),
      _Campo(etiqueta: 'DESTINO', valor: _lugar(valores.destino(t), valores.localidadDestino(t))),
      _Campo(etiqueta: 'REQUISITOS', valor: _requisitos),
      if (min != null && min > 0) _Campo(etiqueta: 'DURACIÓN', valor: '$min min'),
      if (urgente) const _Campo(etiqueta: 'PRIORIDAD', valor: 'URGENTE', color: AppColors.error, negrita: true),
    ];
  }

  List<_Campo> _varios() {
    final List<DateTime> horas = <DateTime>[
      for (final TrasladoEntity t in objetivos)
        if (t.horaProgramada != null) t.horaProgramada!.toLocal(),
    ]..sort();
    final int idas = objetivos.where(valores.esIda).length;
    final Set<String> pacientes = <String>{for (final TrasladoEntity t in objetivos) valores.paciente(t)};
    return <_Campo>[
      _Campo(etiqueta: 'TRASLADOS', valor: '${objetivos.length}', negrita: true),
      if (horas.isNotEmpty)
        _Campo(
          etiqueta: 'FRANJA',
          valor: '${EvaluadorCandidatos.hhmm(horas.first)} – ${EvaluadorCandidatos.hhmm(horas.last)}',
        ),
      _Campo(etiqueta: 'IDAS / VUELTAS', valor: '$idas / ${objetivos.length - idas}'),
      _Campo(etiqueta: 'PACIENTES', valor: '${pacientes.length}'),
      _Campo(etiqueta: 'REQUISITOS', valor: _requisitos),
    ];
  }
}

class _Campo extends StatelessWidget {
  const _Campo({required this.etiqueta, required this.valor, this.color, this.negrita = false});

  final String etiqueta;
  final String valor;
  final Color? color;
  final bool negrita;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: AppColors.gray500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: negrita ? FontWeight.w700 : FontWeight.w500,
              color: color ?? AppColors.gray900,
            ),
          ),
        ],
      ),
    );
  }
}
