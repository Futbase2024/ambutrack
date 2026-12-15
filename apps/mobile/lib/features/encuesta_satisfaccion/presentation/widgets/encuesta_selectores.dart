import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Tarjeta de una pregunta de la encuesta
class EncuestaPregunta extends StatelessWidget {
  const EncuestaPregunta({super.key, required this.titulo, required this.child, this.subtitulo});

  final String titulo;
  final String? subtitulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
          if (sub != null) Text(sub, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Cinco estrellas grandes (1-5) para pulsar con el dedo
class PuntuacionEstrellas extends StatelessWidget {
  const PuntuacionEstrellas({super.key, required this.valor, required this.onChanged});

  final int? valor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final int actual = valor ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        for (int i = 1; i <= 5; i++)
          Semantics(
            button: true,
            label: '$i de 5',
            child: InkResponse(
              onTap: () => onChanged(i),
              radius: 32,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  i <= actual ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 48,
                  color: i <= actual ? AppColors.warning : AppColors.gray300,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Escala 0-10 de "¿Nos recomendaría?" (rojo 0-6, ámbar 7-8, verde 9-10)
class RecomendacionSelector extends StatelessWidget {
  const RecomendacionSelector({super.key, required this.valor, required this.onChanged});

  final int? valor;
  final ValueChanged<int> onChanged;

  static Color colorDe(int n) => n <= 6 ? AppColors.error : (n <= 8 ? AppColors.warning : AppColors.success);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: <Widget>[
            for (int n = 0; n <= 10; n++) _NumeroBoton(numero: n, seleccionado: valor == n, onTap: () => onChanged(n)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text('Nada probable', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            Text('Muy probable', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          ],
        ),
      ],
    );
  }
}

class _NumeroBoton extends StatelessWidget {
  const _NumeroBoton({required this.numero, required this.seleccionado, required this.onTap});

  final int numero;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = RecomendacionSelector.colorDe(numero);
    return Material(
      color: seleccionado ? color : color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: seleccionado ? 1 : 0.3)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Center(
            child: Text(
              '$numero',
              style: AppTextStyles.title.copyWith(color: seleccionado ? Colors.white : color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paciente / Acompañante
class RespondidaPorSelector extends StatelessWidget {
  const RespondidaPorSelector({super.key, required this.valor, required this.onChanged});

  final RespondidaPor valor;
  final ValueChanged<RespondidaPor> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final RespondidaPor r in RespondidaPor.values) ...<Widget>[
          if (r != RespondidaPor.values.first) const SizedBox(width: 12),
          Expanded(
            child: _OpcionBoton(
              label: r.label,
              icon: r == RespondidaPor.paciente ? Icons.personal_injury_outlined : Icons.people_outline,
              seleccionado: r == valor,
              onTap: () => onChanged(r),
            ),
          ),
        ],
      ],
    );
  }
}

class _OpcionBoton extends StatelessWidget {
  const _OpcionBoton({required this.label, required this.icon, required this.seleccionado, required this.onTap});

  final String label;
  final IconData icon;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = seleccionado ? AppColors.primary : AppColors.onSurfaceMuted;
    return Material(
      color: seleccionado ? AppColors.primarySoft : AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: seleccionado ? AppColors.primary : AppColors.outline, width: seleccionado ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(label, style: AppTextStyles.body.copyWith(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
