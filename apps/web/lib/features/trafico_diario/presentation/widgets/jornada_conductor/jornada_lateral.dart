import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_avisos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:material_ui/material_ui.dart';

/// Bloque "Fichaje y vehículo"
class JornadaFichaje extends StatelessWidget {
  const JornadaFichaje({required this.recurso, required this.extras, super.key});

  final RecursoTurno recurso;

  /// null = cargando
  final JornadaExtras? extras;

  @override
  Widget build(BuildContext context) {
    final FichajeTurno? f = recurso.fichaje;
    final int? tarde = f != null && recurso.inicio != null ? f.entrada.difference(recurso.inicio!).inMinutes : null;
    final JornadaExtras? e = extras;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const JornadaSeccionTitulo(texto: 'Fichaje y vehículo', icono: Icons.badge_outlined),
        _Fila(
          etiqueta: 'Entrada',
          valor: f == null
              ? (recurso.fichajesCargados ? 'Sin fichar' : 'No disponible')
              : JornadaFormat.hhmm(f.entrada) +
                    (tarde != null && tarde > PresenciaTurno.tolerancia.inMinutes ? '  ($tarde min tarde)' : ''),
          color: tarde != null && tarde > PresenciaTurno.tolerancia.inMinutes ? AppColors.warning : null,
        ),
        _Fila(etiqueta: 'Salida', valor: f?.cierre == null ? '—' : JornadaFormat.hhmm(f!.cierre)),
        _Fila(
          etiqueta: 'Vehículo',
          valor: recurso.vehiculoCambiado
              ? '${f?.matriculaReal ?? '?'} (planificado ${recurso.matricula})'
              : '${recurso.matricula}${f?.idVehiculoReal != null ? '  (coincide)' : ''}',
          color: recurso.vehiculoCambiado ? AppColors.warning : null,
        ),
        _Fila(etiqueta: 'Validación', valor: _validacion(f?.estadoValidacion)),
        _Fila(
          etiqueta: 'Checklist',
          valor: e == null
              ? 'Cargando…'
              : !e.checklistConsultado
              ? 'No disponible'
              : e.checklistHoy == null
              ? 'Sin hacer hoy'
              : 'Hecho a las ${JornadaFormat.hhmm(e.checklistHoy)}',
          color: e != null && e.checklistConsultado && e.checklistHoy == null ? AppColors.warning : null,
        ),
        _Fila(
          etiqueta: 'GPS',
          valor: e == null
              ? 'Cargando…'
              : e.ultimaUbicacion == null
              ? 'Sin posición'
              : _gps(e.ultimaUbicacion!),
        ),
      ],
    );
  }

  static String _gps(UbicacionVehiculoEntity u) {
    final double? v = u.velocidadKmh;
    return 'Última ${JornadaFormat.hhmm(u.timestamp)}${v != null ? ' · ${v.round()} km/h' : ''}';
  }

  static String _validacion(String? v) => switch (v) {
    'pendiente' => 'Pendiente',
    'aprobado' => 'Aprobado',
    'rechazado' => 'Rechazado',
    'no_requiere' => 'No requiere',
    _ => '—',
  };
}

class _Fila extends StatelessWidget {
  const _Fila({required this.etiqueta, required this.valor, this.color});

  final String etiqueta;
  final String valor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 82,
            child: Text(etiqueta, style: const TextStyle(fontSize: 12, color: AppColors.gray500)),
          ),
          Expanded(
            child: Text(
              valor,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color ?? AppColors.gray800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bloque "Alertas"
class JornadaAlertas extends StatelessWidget {
  const JornadaAlertas({required this.avisos, required this.cargando, super.key});

  final List<AvisoJornada> avisos;

  /// Aún faltan los datos extra (checklist, mantenimiento, GPS)
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        JornadaSeccionTitulo(
          texto: 'Alertas (${avisos.length})',
          icono: Icons.notifications_active_outlined,
          trailing: cargando
              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5))
              : null,
        ),
        if (avisos.isEmpty && !cargando)
          const JornadaBadge(texto: 'Todo en orden', color: AppColors.success, icono: Icons.check_circle_outline),
        for (final AvisoJornada a in avisos) _AvisoFila(aviso: a),
      ],
    );
  }
}

class _AvisoFila extends StatelessWidget {
  const _AvisoFila({required this.aviso});

  final AvisoJornada aviso;

  @override
  Widget build(BuildContext context) {
    final Color color = JornadaFormat.colorAviso(aviso.nivel);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        // Sin borderRadius: Flutter no lo admite con un borde solo a la izquierda
        color: color.withValues(alpha: 0.07),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(JornadaFormat.iconoAviso(aviso.nivel), size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(aviso.texto, style: const TextStyle(fontSize: 12, color: AppColors.gray800)),
          ),
        ],
      ),
    );
  }
}
