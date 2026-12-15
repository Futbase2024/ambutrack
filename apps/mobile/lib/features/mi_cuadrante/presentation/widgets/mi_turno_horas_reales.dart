import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_jornada.dart';

/// Horas reales fichadas bajo el horario planificado:
/// "Real 06:58 – 15:12 · 8 h 14 min", o la entrada si el turno sigue abierto
class MiTurnoHorasReales extends StatelessWidget {
  const MiTurnoHorasReales({super.key, required this.fichaje, required this.finPrevisto});

  final FichajeTurno fichaje;
  final DateTime finPrevisto;

  static final DateFormat _hora = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final DateTime? salida = fichaje.salida;
    final Duration? duracion = fichaje.duracion;
    final bool abierto = salida == null;
    final bool sinSalida = abierto && DateTime.now().isAfter(finPrevisto);
    final Color color = sinSalida ? AppColors.warning : (abierto ? AppColors.info : AppColors.success);
    final String texto = abierto
        ? 'Entrada ${_hora.format(fichaje.entrada)} · ${sinSalida ? 'sin fichar salida' : 'en curso'}'
        : 'Real ${_hora.format(fichaje.entrada)} – ${_hora.format(salida)}'
            '${duracion == null ? '' : ' · ${formatoDuracion(duracion)}'}';
    final SalidaDeclarada? declarada = fichaje.declarada;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(abierto ? Icons.login_rounded : Icons.fact_check_outlined, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                texto,
                style: AppTextStyles.bodySmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        if (declarada != null) ...<Widget>[
          const SizedBox(height: 2),
          _NotaDeclarada(declarada: declarada),
        ],
        if (_equipo(fichaje) case final String equipo) ...<Widget>[
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.onSurfaceMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(equipo, style: AppTextStyles.caption.copyWith(color: AppColors.gray700)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// "1234-ABC · con JUAN PÉREZ" (lo que haya) o null
  static String? _equipo(FichajeTurno f) {
    final String? vehiculo = f.vehiculoMatricula?.trim();
    final String? companero = f.companeroNombre?.trim();
    final List<String> partes = <String>[
      if (vehiculo != null && vehiculo.isNotEmpty) vehiculo,
      if (companero != null && companero.isNotEmpty) 'con ${companero.toUpperCase()}',
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }
}

/// Turno ya terminado sin ningún fichaje
class MiTurnoSinFichaje extends StatelessWidget {
  const MiTurnoSinFichaje({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.report_gmailerrorred_outlined, size: 16, color: AppColors.warning),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Sin fichaje · avisa a coordinación si trabajaste',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// "Salida declarada 14:55 · pendiente de revisar / aceptada / rechazada"
class _NotaDeclarada extends StatelessWidget {
  const _NotaDeclarada({required this.declarada});

  final SalidaDeclarada declarada;

  @override
  Widget build(BuildContext context) {
    final EstadoSalidaDeclarada? estado = declarada.estado;
    final Color color = switch (estado) {
      EstadoSalidaDeclarada.aceptada => AppColors.success,
      EstadoSalidaDeclarada.rechazada => AppColors.error,
      EstadoSalidaDeclarada.pendiente || null => AppColors.warning,
    };
    final String detalle = switch (estado) {
      EstadoSalidaDeclarada.aceptada => 'aceptada',
      EstadoSalidaDeclarada.rechazada => 'rechazada, cuenta la hora del cierre',
      EstadoSalidaDeclarada.pendiente || null => 'pendiente de revisar',
    };
    return Padding(
      padding: const EdgeInsets.only(left: 22),
      child: Text(
        'Salida declarada ${MiTurnoHorasReales._hora.format(declarada.hora.toLocal())} · $detalle',
        style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
