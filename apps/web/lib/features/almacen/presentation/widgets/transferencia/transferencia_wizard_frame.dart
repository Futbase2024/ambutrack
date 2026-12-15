import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Marco común de los asistentes de transferencia: cabecera con pasos, contenido y pie con acciones
class TransferenciaWizardFrame extends StatelessWidget {
  const TransferenciaWizardFrame({
    required this.titulo,
    required this.icono,
    required this.pasos,
    required this.pasoActual,
    required this.child,
    required this.onCerrar,
    this.subtitulo,
    this.onAtras,
    this.onSiguiente,
    this.siguienteLabel = 'Siguiente',
    this.siguienteIcono = Icons.arrow_forward,
    this.ocupado = false,
    this.cerrarLabel = 'Cancelar',
    super.key,
  });

  final String titulo;
  final String? subtitulo;
  final IconData icono;
  final List<String> pasos;
  final int pasoActual;
  final Widget child;
  final VoidCallback onCerrar;
  final VoidCallback? onAtras;

  /// null = botón principal desactivado
  final VoidCallback? onSiguiente;
  final String siguienteLabel;
  final IconData siguienteIcono;
  final bool ocupado;
  final String cerrarLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940, maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Cabecera(titulo: titulo, subtitulo: subtitulo, icono: icono, pasos: pasos, pasoActual: pasoActual),
              Flexible(
                child: Container(
                  color: AppColors.surfacePage,
                  width: double.infinity,
                  child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: child),
                ),
              ),
              _Pie(
                onCerrar: ocupado ? null : onCerrar,
                cerrarLabel: cerrarLabel,
                onAtras: ocupado ? null : onAtras,
                onSiguiente: ocupado ? null : onSiguiente,
                siguienteLabel: siguienteLabel,
                siguienteIcono: siguienteIcono,
                ocupado: ocupado,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.pasos,
    required this.pasoActual,
  });

  final String titulo;
  final String? subtitulo;
  final IconData icono;
  final List<String> pasos;
  final int pasoActual;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900)),
                if (subtitulo != null)
                  Text(
                    subtitulo!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.gray500),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _Pasos(pasos: pasos, actual: pasoActual),
        ],
      ),
    );
  }
}

/// Indicador de pasos: ① Material — ② Destino — ③ Confirmar
class _Pasos extends StatelessWidget {
  const _Pasos({required this.pasos, required this.actual});

  final List<String> pasos;
  final int actual;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < pasos.length; i++) ...<Widget>[
          if (i > 0)
            Container(
              width: 28,
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: i <= actual ? AppColors.primary : AppColors.gray200,
            ),
          _Paso(numero: i + 1, label: pasos[i], hecho: i < actual, activo: i == actual),
        ],
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.label, required this.hecho, required this.activo});

  final int numero;
  final String label;
  final bool hecho;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final Color color = (hecho || activo) ? AppColors.primary : AppColors.gray400;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: activo ? AppColors.primary : (hecho ? AppColors.primary.withValues(alpha: 0.12) : Colors.white),
            border: Border.all(color: color, width: 1.5),
          ),
          child: hecho
              ? const Icon(Icons.check, size: 15, color: AppColors.primary)
              : Text(
                  '$numero',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: activo ? Colors.white : color),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
            color: activo ? AppColors.gray900 : AppColors.gray500,
          ),
        ),
      ],
    );
  }
}

class _Pie extends StatelessWidget {
  const _Pie({
    required this.onCerrar,
    required this.cerrarLabel,
    required this.onAtras,
    required this.onSiguiente,
    required this.siguienteLabel,
    required this.siguienteIcono,
    required this.ocupado,
  });

  final VoidCallback? onCerrar;
  final String cerrarLabel;
  final VoidCallback? onAtras;
  final VoidCallback? onSiguiente;
  final String siguienteLabel;
  final IconData siguienteIcono;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          TextButton(onPressed: onCerrar, child: Text(cerrarLabel)),
          const Spacer(),
          if (onAtras != null || ocupado)
            OutlinedButton.icon(
              onPressed: onAtras,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Atrás'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onSiguiente,
            icon: ocupado
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Icon(siguienteIcono, size: 18),
            label: Text(siguienteLabel),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
