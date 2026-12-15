import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_elementos.dart';
import 'jp_franja_card.dart';
import 'jp_formato.dart';

/// Rejilla 2x2 con los indicadores del día
class JpIndicadoresGrid extends StatelessWidget {
  const JpIndicadoresGrid({super.key, required this.resumen});

  final ResumenJefePersonalEntity resumen;

  @override
  Widget build(BuildContext context) {
    final ResumenJefePersonalEntity r = resumen;
    final bool hayHuecos = r.huecos > 0;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.6,
      children: <Widget>[
        JpIndicador(
          valor: '${r.pendientes}',
          etiqueta: 'Pendientes de aprobar',
          colorValor: r.pendientes > 0 ? AppColors.warning : AppColors.onSurface,
          colorBorde: r.pendientes > 0 ? AppColors.warning.withValues(alpha: 0.4) : null,
          onTap: () => context.go('/jefe-personal/solicitudes'),
        ),
        JpIndicador(
          valor: '${r.fichados}',
          etiqueta: 'Fichados ahora',
          colorValor: AppColors.primary,
          onTap: () => context.go('/jefe-personal/plantilla'),
        ),
        JpIndicador(
          valor: '${r.ausentes}',
          etiqueta: 'Ausentes hoy',
          onTap: () => context.go('/jefe-personal/plantilla'),
        ),
        JpIndicador(
          valor: '${r.huecos}',
          etiqueta: 'Huecos sin cubrir hoy',
          colorValor: hayHuecos ? AppColors.emergency : AppColors.success,
          colorBorde: hayHuecos ? AppColors.error.withValues(alpha: 0.4) : null,
          fondo: hayHuecos ? AppColors.error.withValues(alpha: 0.1) : null,
          onTap: () => context.go('/jefe-personal/cuadrante'),
        ),
      ],
    );
  }
}

/// "Requiere tu atención": solicitudes, fichajes y documentos por caducar
class JpAtencionCard extends StatelessWidget {
  const JpAtencionCard({super.key, required this.resumen});

  final ResumenJefePersonalEntity resumen;

  @override
  Widget build(BuildContext context) {
    final ResumenJefePersonalEntity r = resumen;
    final List<Widget> filas = <Widget>[
      for (final SolicitudPersonalEntity s in r.solicitudes) _FilaSolicitud(solicitud: s),
      for (final FichajeJefaturaEntity f in r.fichajes) _FilaFichaje(fichaje: f),
      for (final DocumentoPersonalCaducidadEntity d in r.documentos) _FilaDocumento(documento: d),
    ];
    if (filas.isEmpty) {
      return AppTarjeta(
        child: Text(
          'Todo al día. No hay nada pendiente.',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
        ),
      );
    }
    return JpListaTarjeta(filas: filas);
  }
}

class _FilaSolicitud extends StatelessWidget {
  const _FilaSolicitud({required this.solicitud});

  final SolicitudPersonalEntity solicitud;

  @override
  Widget build(BuildContext context) {
    final SolicitudPersonalEntity s = solicitud;
    final bool vacaciones = s.tipo == TipoSolicitudPersonal.vacaciones;
    final Color color = vacaciones ? AppColors.warning : AppColors.info;
    final String dias = s.dias == null ? '' : ' · ${s.dias} ${s.dias == 1 ? 'día' : 'días'}';
    return JpFila(
      inicio: JpIconoCuadrado(
        icono: vacaciones ? Icons.beach_access_outlined : Icons.event_busy_outlined,
        color: color,
      ),
      titulo: '${JpFormato.mayus(s.personalNombre)}${s.esPropia ? ' (TÚ)' : ''}',
      subtitulo: '${JpFormato.rangoCorto(s.fechaInicio, s.fechaFin)}$dias',
      fin: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 130),
        child: JpChip.tono(vacaciones ? 'Vacaciones' : s.motivoNombre, color),
      ),
      onTap: () => context.go('/jefe-personal/solicitudes'),
    );
  }
}

class _FilaFichaje extends StatelessWidget {
  const _FilaFichaje({required this.fichaje});

  final FichajeJefaturaEntity fichaje;

  @override
  Widget build(BuildContext context) {
    final FichajeJefaturaEntity f = fichaje;
    final bool fueraBase = f.tipo == TipoFichajeJefatura.fueraBase;
    return JpFila(
      inicio: JpIconoCuadrado(
        icono: fueraBase ? Icons.wrong_location_outlined : Icons.more_time_rounded,
        color: AppColors.error,
      ),
      titulo: JpFormato.mayus(f.personalNombre),
      subtitulo: '${fueraBase ? 'Inicio fuera de base' : 'Entrada'} · ${JpFormato.diaHora(f.inicioAt)}',
      fin: JpChip.tono(fueraBase ? 'Fuera de base' : 'Sin cerrar', AppColors.error),
      onTap: () => context.push('/jefe-personal/fichajes'),
    );
  }
}

class _FilaDocumento extends StatelessWidget {
  const _FilaDocumento({required this.documento});

  final DocumentoPersonalCaducidadEntity documento;

  @override
  Widget build(BuildContext context) {
    final DocumentoPersonalCaducidadEntity d = documento;
    final DateTime? cad = d.fechaCaducidad;
    final int? dias = cad == null ? null : jpDiasHasta(cad);
    final bool vencido = dias != null && dias < 0;
    final Color color = vencido ? AppColors.error : AppColors.warning;
    return JpFila(
      inicio: JpIconoCuadrado(icono: Icons.badge_outlined, color: color),
      titulo: JpFormato.mayus(d.personalNombre),
      subtitulo: cad == null
          ? d.documento
          : '${d.documento} · ${vencido ? 'caducó' : 'caduca'} el ${JpFormato.dia(cad)}',
      fin: dias == null ? null : JpChip.tono(vencido ? 'Caducado' : 'Doc. $dias días', color),
    );
  }
}

/// Días de calendario desde hoy hasta [fecha] (negativo si ya pasó)
int jpDiasHasta(DateTime fecha) {
  final DateTime n = DateTime.now();
  final DateTime f = fecha.toLocal();
  return DateTime(f.year, f.month, f.day).difference(DateTime(n.year, n.month, n.day)).inDays;
}

/// "Cobertura de hoy": una barra por franja
class JpCoberturaHoyCard extends StatelessWidget {
  const JpCoberturaHoyCard({super.key, required this.cobertura});

  final List<CoberturaFranjaEntity> cobertura;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: () => context.go('/jefe-personal/cuadrante'),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < cobertura.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 16),
            _FranjaCobertura(franja: cobertura[i]),
          ],
        ],
      ),
    );
  }
}

class _FranjaCobertura extends StatelessWidget {
  const _FranjaCobertura({required this.franja});

  final CoberturaFranjaEntity franja;

  @override
  Widget build(BuildContext context) {
    final CoberturaFranjaEntity f = franja;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(f.franja.etiqueta, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
            ),
            JpTextoCobertura(franja: f),
          ],
        ),
        const SizedBox(height: 6),
        JpBarraCobertura(cubierto: f.cubierto, requerido: f.requerido),
      ],
    );
  }
}
