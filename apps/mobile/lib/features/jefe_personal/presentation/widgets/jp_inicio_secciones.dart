import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_comunes.dart';
import 'jp_franja_card.dart';
import 'jp_formato.dart';

/// Rejilla 2x2 con los indicadores del día
class JpIndicadoresGrid extends StatelessWidget {
  const JpIndicadoresGrid({super.key, required this.resumen});

  final ResumenJefePersonalEntity resumen;

  @override
  Widget build(BuildContext context) {
    final ResumenJefePersonalEntity r = resumen;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.9,
      children: <Widget>[
        JpIndicador(
          valor: r.pendientes,
          etiqueta: 'Solicitudes pendientes',
          icono: Icons.inbox_rounded,
          color: AppColors.warning,
          onTap: () => context.go('/jefe-personal/solicitudes'),
        ),
        JpIndicador(
          valor: r.fichados,
          etiqueta: 'Fichados ahora',
          icono: Icons.badge_rounded,
          color: AppColors.success,
          onTap: () => context.go('/jefe-personal/plantilla'),
        ),
        JpIndicador(
          valor: r.ausentes,
          etiqueta: 'Ausentes hoy',
          icono: Icons.event_busy_rounded,
          color: AppColors.info,
          onTap: () => context.go('/jefe-personal/plantilla'),
        ),
        JpIndicador(
          valor: r.huecos,
          etiqueta: 'Huecos hoy',
          icono: Icons.warning_amber_rounded,
          color: r.huecos > 0 ? AppColors.error : AppColors.success,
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
    final bool vacio = r.solicitudes.isEmpty && r.fichajes.isEmpty && r.documentos.isEmpty;
    return AppTarjeta(
      child: vacio
          ? Text('Todo al día. No hay nada pendiente.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted))
          : Column(
              children: <Widget>[
                for (final SolicitudPersonalEntity s in r.solicitudes)
                  JpFilaAtencion(
                    icono: Icons.inbox_rounded,
                    color: AppColors.warning,
                    titulo: '${JpFormato.mayus(s.personalNombre)}${s.esPropia ? ' (tuya)' : ''}',
                    subtitulo: '${s.motivoNombre} · ${JpFormato.rango(s.fechaInicio, s.fechaFin)}',
                    onTap: () => context.go('/jefe-personal/solicitudes'),
                  ),
                for (final FichajeJefaturaEntity f in r.fichajes)
                  JpFilaAtencion(
                    icono: f.tipo == TipoFichajeJefatura.fueraBase ? Icons.wrong_location_rounded : Icons.timer_off_rounded,
                    color: AppColors.error,
                    titulo: JpFormato.mayus(f.personalNombre),
                    subtitulo: f.tipo == TipoFichajeJefatura.fueraBase
                        ? 'Inicio fuera de base · ${JpFormato.diaHora(f.inicioAt)}'
                        : 'Jornada sin cerrar · ${JpFormato.diaHora(f.inicioAt)}',
                    onTap: () => context.push('/jefe-personal/fichajes'),
                  ),
                for (final DocumentoPersonalCaducidadEntity d in r.documentos)
                  JpFilaAtencion(
                    icono: Icons.description_outlined,
                    color: AppColors.info,
                    titulo: '${d.documento} · ${JpFormato.mayus(d.personalNombre ?? '')}',
                    subtitulo: d.fechaCaducidad == null ? null : 'Caduca el ${JpFormato.dia(d.fechaCaducidad!)}',
                  ),
              ],
            ),
    );
  }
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
          for (final CoberturaFranjaEntity f in cobertura)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: Text(f.franja.etiqueta, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface))),
                      Text(
                        '${f.cubierto}/${f.requerido}${f.huecos > 0 ? ' · ${f.huecos} huecos' : ''}',
                        style: AppTextStyles.caption.copyWith(
                          color: f.huecos > 0 ? AppColors.error : AppColors.onSurfaceMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  JpBarraCobertura(cubierto: f.cubierto, requerido: f.requerido),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
