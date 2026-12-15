import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Chip pill sin punto, ajustado al texto (paleta Stitch de jefaturas)
class JpChip extends StatelessWidget {
  const JpChip({super.key, required this.texto, required this.fondo, this.colorTexto = AppColors.onSurface});

  /// Tono suave del [color] (fondo al 15 %) con texto oscuro
  JpChip.tono(this.texto, Color color, {super.key})
    : fondo = color.withValues(alpha: 0.15),
      colorTexto = color == AppColors.info ? AppColors.onPrimarySoft : AppColors.onSurface;

  /// Verde "al día / en turno / cubierto"
  const JpChip.ok(this.texto, {super.key}) : fondo = AppColors.secondarySoft, colorTexto = AppColors.onSecondary;

  /// Gris "libre / sin dato"
  const JpChip.neutro(this.texto, {super.key}) : fondo = AppColors.surfaceSubtle, colorTexto = AppColors.onSurface;

  final String texto;
  final Color fondo;
  final Color colorTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.caption.copyWith(color: colorTexto, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Chip del estado de hoy de un trabajador
class JpChipPersonal extends StatelessWidget {
  const JpChipPersonal({super.key, required this.estado});

  final EstadoPersonalHoy estado;

  @override
  Widget build(BuildContext context) => switch (estado) {
    EstadoPersonalHoy.enTurno => const JpChip.ok('En turno'),
    EstadoPersonalHoy.ausente => JpChip.tono('Ausente', AppColors.error),
    EstadoPersonalHoy.libre => const JpChip.neutro('Libre'),
  };
}

/// Chip del estado de una solicitud
class JpChipSolicitud extends StatelessWidget {
  const JpChipSolicitud({super.key, required this.estado});

  final EstadoSolicitudPersonal estado;

  @override
  Widget build(BuildContext context) => switch (estado) {
    EstadoSolicitudPersonal.pendiente => JpChip.tono('Pendiente', AppColors.warning),
    EstadoSolicitudPersonal.aprobada => const JpChip.ok('Aprobada'),
    EstadoSolicitudPersonal.rechazada => JpChip.tono('Rechazada', AppColors.error),
  };
}

/// Icono dentro de un cuadrado redondeado con fondo del color al 15 %
class JpIconoCuadrado extends StatelessWidget {
  const JpIconoCuadrado({super.key, required this.icono, required this.color, this.tamano = 40});

  final IconData icono;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
      child: Icon(icono, size: tamano / 2, color: color),
    );
  }
}

/// Avatar circular con las iniciales del nombre
class JpAvatar extends StatelessWidget {
  const JpAvatar({
    super.key,
    required this.nombre,
    this.tamano = 44,
    this.fondo = AppColors.primarySoft,
    this.colorTexto = AppColors.primary,
  });

  final String nombre;
  final double tamano;
  final Color fondo;
  final Color colorTexto;

  static String iniciales(String nombre) {
    final Iterable<String> partes = nombre.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty);
    return partes.take(2).map((String p) => p[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, shape: BoxShape.circle),
      child: Text(
        iniciales(nombre),
        style: (tamano > 48 ? AppTextStyles.title : AppTextStyles.caption.copyWith(fontSize: 14)).copyWith(
          color: colorTexto,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Fila de lista: elemento inicial, título, subtítulo y elemento final
class JpFila extends StatelessWidget {
  const JpFila({super.key, required this.titulo, this.subtitulo, this.inicio, this.fin, this.onTap});

  final String titulo;
  final String? subtitulo;
  final Widget? inicio;
  final Widget? fin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              if (inicio != null) ...<Widget>[inicio!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                    ),
                    if (sub != null && sub.isNotEmpty)
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.onSurfaceMuted,
                          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
              if (fin != null) ...<Widget>[const SizedBox(width: 8), fin!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta que agrupa filas separadas por una línea fina
class JpListaTarjeta extends StatelessWidget {
  const JpListaTarjeta({super.key, required this.filas});

  final List<Widget> filas;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < filas.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.outline),
            filas[i],
          ],
        ],
      ),
    );
  }
}

/// Indicador numérico: cifra grande arriba y etiqueta debajo
class JpIndicador extends StatelessWidget {
  const JpIndicador({
    super.key,
    required this.valor,
    required this.etiqueta,
    this.colorValor = AppColors.onSurface,
    this.colorBorde,
    this.fondo,
    this.onTap,
  });

  final String valor;
  final String etiqueta;
  final Color colorValor;
  final Color? colorBorde;
  final Color? fondo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fondo ?? AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorBorde ?? AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                valor,
                style: AppTextStyles.display.copyWith(
                  color: colorValor,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              Text(etiqueta, maxLines: 2, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}
