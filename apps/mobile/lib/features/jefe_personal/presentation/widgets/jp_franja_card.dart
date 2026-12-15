import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_elementos.dart';
import 'jp_formato.dart';

/// Asignar un hueco de la franja (dotación opcional)
typedef JpOnAsignarHueco = void Function(CoberturaFranjaEntity franja, HuecoDotacionEntity hueco);

/// Franja del cuadrante: título con horario y cobertura, huecos sin cubrir y trabajadores asignados
class JpFranjaSeccion extends StatelessWidget {
  const JpFranjaSeccion({super.key, required this.franja, this.onAsignar});

  final CoberturaFranjaEntity franja;

  /// null = no se puede asignar (día pasado)
  final JpOnAsignarHueco? onAsignar;

  /// Huecos agrupados por dotación; si no hay detalle, uno genérico con el total
  List<HuecoDotacionEntity> get _huecos {
    final CoberturaFranjaEntity f = franja;
    if (f.huecos == 0) {
      return const <HuecoDotacionEntity>[];
    }
    return f.huecosDetalle.isNotEmpty ? f.huecosDetalle : <HuecoDotacionEntity>[HuecoDotacionEntity(faltan: f.huecos)];
  }

  @override
  Widget build(BuildContext context) {
    final CoberturaFranjaEntity f = franja;
    final JpOnAsignarHueco? asignar = onAsignar;
    final List<Widget> filas = <Widget>[
      for (final HuecoDotacionEntity h in _huecos)
        _HuecoFila(hueco: h, onAsignar: asignar == null ? null : () => asignar(f, h)),
      for (final TurnoCuadranteEntity t in f.turnos) _TurnoFila(turno: t),
    ];
    final String? horario = f.horario;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  horario == null ? f.franja.etiqueta : '${f.franja.etiqueta} · $horario',
                  style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
                ),
              ),
              JpTextoCobertura(franja: f),
            ],
          ),
        ),
        if (filas.isEmpty)
          AppTarjeta(
            child: Text(
              'Sin turnos asignados',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
            ),
          )
        else
          for (int i = 0; i < filas.length; i++) ...<Widget>[if (i > 0) const SizedBox(height: 8), filas[i]],
      ],
    );
  }
}

/// "12 / 12 cubiertos" en verde o "6 / 8 · 2 huecos" en rojo
class JpTextoCobertura extends StatelessWidget {
  const JpTextoCobertura({super.key, required this.franja});

  final CoberturaFranjaEntity franja;

  @override
  Widget build(BuildContext context) {
    final CoberturaFranjaEntity f = franja;
    final bool huecos = f.huecos > 0;
    final String texto = f.requerido == 0
        ? '${f.turnos.length} asignados'
        : huecos
        ? '${f.cubierto} / ${f.requerido} · ${f.huecos} ${f.huecos == 1 ? 'hueco' : 'huecos'}'
        : '${f.cubierto} / ${f.requerido} cubiertos';
    return Text(
      texto,
      style: AppTextStyles.caption.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: f.requerido == 0 ? AppColors.onSurfaceMuted : (huecos ? AppColors.emergency : AppColors.success),
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Barra de progreso de puestos cubiertos (verde completa, roja con huecos)
class JpBarraCobertura extends StatelessWidget {
  const JpBarraCobertura({super.key, required this.cubierto, required this.requerido});

  final int cubierto;
  final int requerido;

  @override
  Widget build(BuildContext context) {
    final double ratio = requerido == 0 ? 1 : (cubierto / requerido).clamp(0, 1).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: ratio,
        minHeight: 10,
        backgroundColor: AppColors.surfaceSubtle,
        color: ratio >= 1 ? AppColors.success : AppColors.emergency,
      ),
    );
  }
}

class _HuecoFila extends StatelessWidget {
  const _HuecoFila({required this.hueco, this.onAsignar});

  final HuecoDotacionEntity hueco;
  final VoidCallback? onAsignar;

  @override
  Widget build(BuildContext context) {
    final HuecoDotacionEntity h = hueco;
    final VoidCallback? asignar = onAsignar;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: JpFila(
        inicio: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
          child: const Icon(Icons.person_off_outlined, size: 20, color: Colors.white),
        ),
        titulo: h.faltan == 1 ? 'Hueco sin cubrir' : '${h.faltan} huecos sin cubrir',
        subtitulo: <String?>[h.dotacion, h.base].whereType<String>().join(' · '),
        fin: asignar == null
            ? null
            : FilledButton(
                onPressed: asignar,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Asignar'),
              ),
      ),
    );
  }
}

class _TurnoFila extends StatelessWidget {
  const _TurnoFila({required this.turno});

  final TurnoCuadranteEntity turno;

  @override
  Widget build(BuildContext context) {
    final TurnoCuadranteEntity t = turno;
    final String horario = <String?>[t.horaInicio, t.horaFin].whereType<String>().join('–');
    final String? matricula = t.matricula;
    return AppTarjeta(
      padding: EdgeInsets.zero,
      child: JpFila(
        inicio: JpAvatar(
          nombre: t.nombre,
          tamano: 40,
          fondo: t.ausente ? AppColors.error.withValues(alpha: 0.15) : AppColors.primarySoft,
          colorTexto: t.ausente ? AppColors.onSurface : AppColors.primary,
        ),
        titulo: JpFormato.mayus(t.nombre),
        subtitulo: <String?>[
          t.categoria,
          if (matricula != null) 'Unidad $matricula',
          t.base,
          if (horario.isNotEmpty) horario,
        ].whereType<String>().join(' · '),
        fin: t.ausente ? JpChip.tono('Ausente', AppColors.error) : const JpChip.ok('Cubierto'),
      ),
    );
  }
}
