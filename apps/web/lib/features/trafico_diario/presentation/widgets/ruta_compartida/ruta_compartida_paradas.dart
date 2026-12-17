import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final DateFormat _hhmm = DateFormat('HH:mm');

String _hora(DateTime? d) => d == null ? '--:--' : _hhmm.format(d);

/// Resumen: tiempo total, ahorro y si el orden es óptimo
class RutaCompartidaResumen extends StatelessWidget {
  const RutaCompartidaResumen({required this.propuesta, super.key});

  final PropuestaRutaCompartida propuesta;

  @override
  Widget build(BuildContext context) {
    final RutaCompartida r = propuesta.ruta;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: <Widget>[
        _Dato(icono: Icons.flag_outlined, texto: '${r.paradas.length} paradas', color: AppColors.gray700),
        _Dato(icono: Icons.schedule, texto: '${r.minutosTotales} min en total', color: AppColors.primary),
        if (r.minutosAhorrados > 0)
          _Dato(
            icono: Icons.savings_outlined,
            texto: 'Ahorra ${r.minutosAhorrados} min frente a hacerlos por separado',
            color: AppColors.success,
          ),
        _Dato(
          icono: r.optima ? Icons.verified_outlined : Icons.auto_graph,
          texto: r.optima ? 'Orden óptimo' : 'Orden aproximado (muchos traslados)',
          color: AppColors.gray700,
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(texto, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

/// Lista de paradas en orden, con salida, hora estimada y pacientes a bordo
class RutaCompartidaParadas extends StatelessWidget {
  const RutaCompartidaParadas({required this.propuesta, super.key});

  final PropuestaRutaCompartida propuesta;

  @override
  Widget build(BuildContext context) {
    final List<ParadaRuta> paradas = propuesta.ruta.paradas;
    return ListView.separated(
      itemCount: paradas.length + 1,
      separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.gray200),
      itemBuilder: (BuildContext _, int i) {
        if (i == 0) {
          return _FilaParada(
            numero: null,
            color: AppColors.gray800,
            titulo: propuesta.salidaGps ? 'Salida desde la posición actual' : 'Salida (sin GPS)',
            subtitulo: propuesta.salidaGps ? 'Última posición GPS del vehículo' : 'Se empieza en la primera recogida',
            hora: _hora(propuesta.horaSalida),
          );
        }
        final ParadaRuta p = paradas[i - 1];
        final TrasladoEntity? t = propuesta.traslados[p.pasajero.id];
        final DateTime? cita = t?.horaProgramada?.toLocal();
        final DateTime? llegada = propuesta.horaDe(p);
        final int retraso = _minutosTarde(p, llegada, cita);
        return _FilaParada(
          numero: i,
          color: p.esRecogida ? AppColors.primary : AppColors.success,
          titulo: '${p.esRecogida ? 'Recoger' : 'Dejar'} · ${p.pasajero.nombre ?? ''}',
          subtitulo: p.punto.nombre ?? '',
          hora: _hora(llegada),
          horaColor: retraso > 0 ? AppColors.error : AppColors.gray900,
          detalle: <String>[
            if (p.esperaSegundos >= 60) 'espera ${(p.esperaSegundos / 60).round()} min',
            if (!p.esRecogida && cita != null) 'cita ${_hora(cita)}',
            if (retraso > 0) '$retraso min tarde',
            '${p.aBordo} a bordo',
            if (p.pasajero.camilla) 'camilla',
          ].join(' · '),
        );
      },
    );
  }
}

/// Minutos de retraso al dejar al paciente respecto a su cita (0 = a tiempo)
int _minutosTarde(ParadaRuta p, DateTime? llegada, DateTime? cita) {
  if (p.esRecogida || llegada == null || cita == null) {
    return 0;
  }
  final DateTime c = DateTime(llegada.year, llegada.month, llegada.day, cita.hour, cita.minute);
  final int min = llegada.difference(c).inMinutes;
  return min > 0 ? min : 0;
}

class _FilaParada extends StatelessWidget {
  const _FilaParada({
    required this.numero,
    required this.color,
    required this.titulo,
    required this.subtitulo,
    required this.hora,
    this.horaColor = AppColors.gray900,
    this.detalle,
  });

  final int? numero;
  final Color color;
  final String titulo;
  final String subtitulo;
  final String hora;
  final Color horaColor;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 13,
            backgroundColor: color,
            child: numero == null
                ? const Icon(Icons.local_shipping, size: 14, color: Colors.white)
                : Text('$numero', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
                if (subtitulo.isNotEmpty)
                  Text(subtitulo, style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
                if (detalle != null && detalle!.isNotEmpty)
                  Text(detalle!, style: const TextStyle(fontSize: 11.5, color: AppColors.gray500)),
              ],
            ),
          ),
          Text(hora, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: horaColor)),
        ],
      ),
    );
  }
}
