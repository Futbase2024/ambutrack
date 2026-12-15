import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'averia_opciones.dart';

/// Etiqueta de sección del formulario (label-lg)
class AveriaEtiqueta extends StatelessWidget {
  const AveriaEtiqueta(this.texto, {super.key, this.trailing});

  final String texto;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final String? extra = trailing;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(texto, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface))),
          if (extra != null) Text(extra, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        ],
      ),
    );
  }
}

/// Rejilla de categorías: 2 columnas; "Otro" ocupa la fila entera
class CategoriaAveriaSelector extends StatelessWidget {
  const CategoriaAveriaSelector({super.key, required this.seleccionada, required this.onChanged});

  final CategoriaAveria? seleccionada;
  final ValueChanged<CategoriaAveria>? onChanged;

  @override
  Widget build(BuildContext context) {
    const List<CategoriaAveria> enRejilla = <CategoriaAveria>[
      CategoriaAveria.motor,
      CategoriaAveria.neumaticos,
      CategoriaAveria.lucesSirena,
      CategoriaAveria.climatizacion,
      CategoriaAveria.materialSanitario,
      CategoriaAveria.carroceria,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < enRejilla.length; i += 2) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _CategoriaBoton(categoria: enRejilla[i], seleccionada: seleccionada, onChanged: onChanged),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CategoriaBoton(categoria: enRejilla[i + 1], seleccionada: seleccionada, onChanged: onChanged),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        _CategoriaBoton(categoria: CategoriaAveria.otro, seleccionada: seleccionada, onChanged: onChanged),
      ],
    );
  }
}

class _CategoriaBoton extends StatelessWidget {
  const _CategoriaBoton({required this.categoria, required this.seleccionada, required this.onChanged});

  final CategoriaAveria categoria;
  final CategoriaAveria? seleccionada;
  final ValueChanged<CategoriaAveria>? onChanged;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(12);
    final bool activa = seleccionada == categoria;
    final ValueChanged<CategoriaAveria>? cambiar = onChanged;
    return Semantics(
      button: true,
      selected: activa,
      child: Material(
        color: activa ? AppColors.primarySoft : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: radio,
          side: BorderSide(color: activa ? AppColors.primary : AppColors.outline, width: activa ? 2 : 1),
        ),
        child: InkWell(
          onTap: cambiar == null ? null : () => cambiar(categoria),
          borderRadius: radio,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: <Widget>[
                Icon(categoria.icono, size: 20, color: activa ? AppColors.primary : AppColors.onSurfaceMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    categoria.etiqueta,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: activa ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gravedad en 3 botones con punto de color
class GravedadAveriaSelector extends StatelessWidget {
  const GravedadAveriaSelector({super.key, required this.seleccionada, required this.onChanged});

  final GravedadAveria seleccionada;
  final ValueChanged<GravedadAveria>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<GravedadAveria>? cambiar = onChanged;
    return Row(
      children: <Widget>[
        for (final GravedadAveria g in GravedadAveria.values) ...<Widget>[
          if (g != GravedadAveria.values.first) const SizedBox(width: 8),
          Expanded(
            child: _GravedadBoton(
              gravedad: g,
              activa: g == seleccionada,
              onTap: cambiar == null ? null : () => cambiar(g),
            ),
          ),
        ],
      ],
    );
  }
}

class _GravedadBoton extends StatelessWidget {
  const _GravedadBoton({required this.gravedad, required this.activa, required this.onTap});

  final GravedadAveria gravedad;
  final bool activa;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: activa,
      child: Material(
        color: activa ? gravedad.color.withValues(alpha: 0.15) : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: radio,
          side: BorderSide(color: activa ? gravedad.color : AppColors.outline, width: activa ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radio,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: gravedad.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  gravedad.etiqueta,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta roja con el interruptor "El vehículo NO puede circular"
class NoPuedeCircularSwitch extends StatelessWidget {
  const NoPuedeCircularSwitch({super.key, required this.valor, required this.onChanged});

  final bool valor;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.emergency.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.block, size: 22, color: AppColors.emergency),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'El vehículo NO puede circular',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.onSurface),
            ),
          ),
          Switch(
            value: valor,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.emergency,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.outline,
            trackOutlineColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          ),
        ],
      ),
    );
  }
}
