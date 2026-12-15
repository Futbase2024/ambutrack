import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Selector de año: ‹ 2026 ›
class DiasAnualesSelectorAnio extends StatelessWidget {
  const DiasAnualesSelectorAnio({required this.anio, required this.onCambiar, super.key});

  final int anio;

  /// null mientras carga
  final ValueChanged<int>? onCambiar;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<int>? cambiar = onCambiar;
    return Row(
      children: <Widget>[
        const Text('Año', style: TextStyle(fontSize: 12, color: AppColors.gray500)),
        const SizedBox(width: 8),
        IconButton(
          onPressed: cambiar == null ? null : () => cambiar(anio - 1),
          tooltip: 'Año anterior',
          icon: const Icon(Icons.chevron_left, size: 18),
          visualDensity: VisualDensity.compact,
        ),
        Text(
          '$anio',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900),
        ),
        IconButton(
          onPressed: cambiar == null ? null : () => cambiar(anio + 1),
          tooltip: 'Año siguiente',
          icon: const Icon(Icons.chevron_right, size: 18),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// Fila del saldo: motivo · total · aprobados · pendientes · disponibles · acciones
class DiasAnualesFila extends StatelessWidget {
  const DiasAnualesFila({required SaldoAusenciaEntity this.saldo, this.onEditar, this.onRestablecer, super.key});

  const DiasAnualesFila.cabecera({super.key}) : saldo = null, onEditar = null, onRestablecer = null;

  final SaldoAusenciaEntity? saldo;
  final VoidCallback? onEditar;
  final VoidCallback? onRestablecer;

  static const TextStyle _cab = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.gray500);
  static const TextStyle _num = TextStyle(fontSize: 12, color: AppColors.gray800);

  @override
  Widget build(BuildContext context) {
    final SaldoAusenciaEntity? s = saldo;
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.gray100)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: s == null ? const Text('Motivo', style: _cab) : _Motivo(saldo: s),
          ),
          _Num(texto: s == null ? 'Total' : '${s.diasTotales}', estilo: s == null ? _cab : _num),
          _Num(texto: s == null ? 'Aprob.' : '${s.diasAprobados}', estilo: s == null ? _cab : _num),
          _Num(texto: s == null ? 'Pend.' : '${s.diasPendientes}', estilo: s == null ? _cab : _num),
          _Num(
            texto: s == null ? 'Disp.' : '${s.diasDisponibles}',
            estilo: s == null
                ? _cab
                : _num.copyWith(
                    fontWeight: FontWeight.w700,
                    color: s.diasDisponibles < 0 ? AppColors.error : AppColors.success,
                  ),
          ),
          SizedBox(
            width: 64,
            child: _Acciones(onEditar: onEditar, onRestablecer: onRestablecer),
          ),
        ],
      ),
    );
  }
}

class _Motivo extends StatelessWidget {
  const _Motivo({required this.saldo});

  final SaldoAusenciaEntity saldo;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          saldo.nombre,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray800),
        ),
        _Etiqueta(texto: saldo.computoDias.esNaturales ? 'Naturales' : 'Laborables', color: AppColors.gray500),
        if (saldo.ajustado) const _Etiqueta(texto: 'Ajustado', color: AppColors.info),
      ],
    );
  }
}

/// Etiqueta pequeña ajustada al texto (cómputo, ajustado)
class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(texto, style: TextStyle(fontSize: 10.5, color: color)),
    );
  }
}

class _Num extends StatelessWidget {
  const _Num({required this.texto, required this.estilo});

  final String texto;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      child: Text(texto, textAlign: TextAlign.end, style: estilo),
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({required this.onEditar, required this.onRestablecer});

  final VoidCallback? onEditar;
  final VoidCallback? onRestablecer;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        if (onRestablecer != null)
          IconButton(
            onPressed: onRestablecer,
            tooltip: 'Restablecer al valor de la empresa',
            icon: const Icon(Icons.restart_alt, size: 16),
            color: AppColors.warning,
            visualDensity: VisualDensity.compact,
          ),
        if (onEditar != null)
          IconButton(
            onPressed: onEditar,
            tooltip: 'Ajustar días de este trabajador',
            icon: const Icon(Icons.edit_outlined, size: 16),
            color: AppColors.secondaryLight,
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}
