import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';

/// Qué hacer con el parte en PDF
enum AccionPartePdf { imprimir, compartir }

/// Diálogo "Parte diario en PDF": imprimir/guardar o compartir (diseño Stitch).
///
/// Devuelve la acción elegida o null si se cierra con la X.
Future<AccionPartePdf?> showPartePdfDialogo(BuildContext context, {required DateTime dia, String? matricula}) {
  return showDialog<AccionPartePdf>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PartePdfDialogo(dia: dia, matricula: matricula),
  );
}

class _PartePdfDialogo extends StatelessWidget {
  const _PartePdfDialogo({required this.dia, required this.matricula});

  final DateTime dia;
  final String? matricula;

  String get _subtitulo {
    final String fecha = DateFormat("EEEE, d 'de' MMMM", 'es').format(dia);
    final String capitalizada = '${fecha[0].toUpperCase()}${fecha.substring(1)}';
    final String? m = matricula;
    return m == null || m.isEmpty ? capitalizada : '$capitalizada · Vehículo $m';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.outline),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.gray900.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                  child: _Contenido(subtitulo: _subtitulo),
                ),
                const Positioned(top: 12, right: 12, child: _BotonCerrar()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.subtitulo});

  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
          child: const Icon(Icons.picture_as_pdf, size: 30, color: AppColors.primary),
        ),
        const SizedBox(height: 16),
        const Text(
          'Parte diario en PDF',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onSurface, height: 1.25),
        ),
        const SizedBox(height: 8),
        Text(
          subtitulo,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppColors.onSurfaceMuted, height: 1.4),
        ),
        const SizedBox(height: 20),
        const IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _OpcionPdf(
                  accion: AccionPartePdf.imprimir,
                  icono: Icons.print_outlined,
                  texto: 'Imprimir\no guardar',
                  destacada: false,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _OpcionPdf(
                  accion: AccionPartePdf.compartir,
                  icono: Icons.ios_share,
                  texto: 'Compartir',
                  destacada: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tarjeta de opción: icono en cuadrado tintado + texto
class _OpcionPdf extends StatelessWidget {
  const _OpcionPdf({required this.accion, required this.icono, required this.texto, required this.destacada});

  final AccionPartePdf accion;
  final IconData icono;
  final String texto;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final Color frente = destacada ? Colors.white : AppColors.primary;
    return Material(
      color: destacada ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: destacada ? BorderSide.none : const BorderSide(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(accion),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: destacada ? Colors.white.withValues(alpha: 0.16) : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: frente, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                  color: destacada ? Colors.white : AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonCerrar extends StatelessWidget {
  const _BotonCerrar();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSubtle,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.close, size: 20, color: AppColors.onSurfaceMuted),
        ),
      ),
    );
  }
}
