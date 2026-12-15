import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:material_ui/material_ui.dart';

// Catálogo de estados del sistema (diseño Stitch "Estados del sistema"):
// vacío, carga de rejilla, error de conexión, 404 y sin permisos.

/// Estado vacío: icono en círculo suave, título, texto y acción opcional
class AppEstadoVacio extends StatelessWidget {
  const AppEstadoVacio({
    required this.titulo,
    this.mensaje,
    this.icono = Icons.inbox_outlined,
    this.color = AppColors.primary,
    this.accionLabel,
    this.onAccion,
    super.key,
  });

  final String titulo;
  final String? mensaje;
  final IconData icono;
  final Color color;
  final String? accionLabel;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _IconoCirculo(icono: icono, color: color),
              const SizedBox(height: 12),
              Text(titulo, textAlign: TextAlign.center, style: AppTypography.sectionTitle),
              if (mensaje != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  mensaje!,
                  textAlign: TextAlign.center,
                  style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted, height: 1.45),
                ),
              ],
              if (accionLabel != null && onAccion != null) ...<Widget>[
                const SizedBox(height: 16),
                FilledButton(onPressed: onAccion, child: Text(accionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Error al cargar: si parece un fallo de red muestra "Error de conexión" con icono wifi_off
class AppEstadoError extends StatelessWidget {
  const AppEstadoError({required this.mensaje, required this.onReintentar, this.titulo, super.key});

  final String mensaje;
  final VoidCallback onReintentar;

  /// Título para errores que no son de red (por defecto "No se pudieron cargar los datos")
  final String? titulo;

  static final RegExp _red = RegExp(
    'socket|network|failed host lookup|xmlhttprequest|connection|timeout|clientexception|failed to fetch',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    final bool red = _red.hasMatch(mensaje);
    return AppEstadoVacio(
      icono: red ? Icons.wifi_off_rounded : Icons.error_outline,
      color: AppColors.error,
      titulo: red ? 'Error de conexión' : (titulo ?? 'No se pudieron cargar los datos'),
      mensaje: red
          ? 'No se ha podido conectar con el servidor de EmerTrack. Comprueba tu red e inténtalo de nuevo.'
          : mensaje,
      accionLabel: red ? 'Reintentar conexión' : 'Reintentar',
      onAccion: onReintentar,
    );
  }
}

/// Esqueleto de rejilla de gestión mientras se cargan los datos por primera vez
class AppGridSkeleton extends StatefulWidget {
  const AppGridSkeleton({this.filas = 12, super.key});

  final int filas;

  @override
  State<AppGridSkeleton> createState() => _AppGridSkeletonState();
}

class _AppGridSkeletonState extends State<AppGridSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  static const List<List<double>> _anchos = <List<double>>[
    <double>[48, 96, 160, 64, 80],
    <double>[48, 80, 128, 80, 64],
    <double>[48, 96, 144, 64, 96],
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1).animate(_c),
      child: DecoratedBox(
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.outline)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const _FilaSkeleton(anchos: <double>[48, 96, 144, 80, 72], cabecera: true),
            for (int i = 0; i < widget.filas; i++)
              _FilaSkeleton(anchos: _anchos[i % _anchos.length], alterna: i.isOdd),
          ],
        ),
      ),
    );
  }
}

class _FilaSkeleton extends StatelessWidget {
  const _FilaSkeleton({required this.anchos, this.cabecera = false, this.alterna = false});

  final List<double> anchos;
  final bool cabecera;
  final bool alterna;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: cabecera ? AppColors.surfaceSubtle : (alterna ? AppColors.surfacePage : Colors.white),
        border: const Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          for (final double w in anchos) ...<Widget>[
            Container(
              width: w,
              height: 10,
              decoration: BoxDecoration(
                color: cabecera ? AppColors.outline : AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 18),
          ],
        ],
      ),
    );
  }
}

/// Tarjeta de página de error (404 / 403) centrada en la pantalla
class AppEstadoPagina extends StatelessWidget {
  const AppEstadoPagina({
    required this.titulo,
    required this.mensaje,
    required this.accionLabel,
    required this.onAccion,
    this.codigo,
    this.icono,
    this.color = AppColors.primary,
    super.key,
  });

  /// Código grande en monoespaciada (p. ej. "404"); si es null se muestra [icono]
  final String? codigo;
  final IconData? icono;
  final Color color;
  final String titulo;
  final String mensaje;
  final String accionLabel;
  final VoidCallback onAccion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.outline),
          boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.05), blurRadius: 12)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (codigo != null)
              Text(codigo!, style: AppTypography.monoCode.copyWith(fontSize: 40, fontWeight: FontWeight.w700, color: color))
            else
              _IconoCirculo(icono: icono ?? Icons.lock_outline, color: color),
            const SizedBox(height: 10),
            Text(titulo, textAlign: TextAlign.center, style: AppTypography.sectionTitle),
            const SizedBox(height: 6),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(color: AppColors.onSurfaceMuted, height: 1.45),
            ),
            const SizedBox(height: 18),
            OutlinedButton(onPressed: onAccion, child: Text(accionLabel)),
          ],
        ),
      ),
    );
  }
}

class _IconoCirculo extends StatelessWidget {
  const _IconoCirculo({required this.icono, required this.color});

  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
      child: Icon(icono, size: 26, color: color),
    );
  }
}
