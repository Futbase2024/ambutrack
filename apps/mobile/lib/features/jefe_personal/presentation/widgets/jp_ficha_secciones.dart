import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_comunes.dart';
import 'jp_formato.dart';

/// Cabecera de la ficha: estado de hoy y datos de contacto
class JpFichaContacto extends StatelessWidget {
  const JpFichaContacto({super.key, required this.personal});

  final PersonalEstadoEntity personal;

  @override
  Widget build(BuildContext context) {
    final PersonalEstadoEntity p = personal;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: AppBadgeEstado(estilo: JpFormato.badgePersonal(p.estado)),
          ),
          if (p.detalle != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(p.detalle!, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          ],
          const SizedBox(height: 4),
          JpFilaAtencion(icono: Icons.work_outline_rounded, color: AppColors.primary, titulo: p.categoria ?? 'Sin categoría'),
          JpFilaAtencion(icono: Icons.phone_outlined, color: AppColors.primary, titulo: p.telefono ?? 'Sin teléfono'),
          JpFilaAtencion(icono: Icons.mail_outline_rounded, color: AppColors.primary, titulo: p.email ?? 'Sin email'),
        ],
      ),
    );
  }
}

/// Saldos de días por motivo del año en curso
class JpFichaSaldos extends StatelessWidget {
  const JpFichaSaldos({super.key, required this.saldos});

  final List<SaldoAusenciaEntity> saldos;

  @override
  Widget build(BuildContext context) {
    if (saldos.isEmpty) {
      return const _Vacio('Sin cupos de días configurados');
    }
    return AppTarjeta(
      child: Column(
        children: <Widget>[
          for (final SaldoAusenciaEntity s in saldos)
            JpFilaAtencion(
              icono: s.esVacaciones ? Icons.beach_access_outlined : Icons.event_note_outlined,
              color: AppColors.success,
              titulo: '${s.nombre}: ${s.diasDisponibles} de ${s.diasTotales} disponibles',
              subtitulo: '${s.diasAprobados} aprobados · ${s.diasPendientes} pendientes',
            ),
        ],
      ),
    );
  }
}

/// Últimos fichajes del trabajador
class JpFichaFichajes extends StatelessWidget {
  const JpFichaFichajes({super.key, required this.fichajes});

  final List<RegistroFichajeEntity> fichajes;

  @override
  Widget build(BuildContext context) {
    if (fichajes.isEmpty) {
      return const _Vacio('Sin fichajes recientes');
    }
    return AppTarjeta(
      child: Column(
        children: <Widget>[
          for (final RegistroFichajeEntity r in fichajes)
            JpFilaAtencion(
              icono: r.tipo == 'entrada' ? Icons.login_rounded : Icons.logout_rounded,
              color: r.tipo == 'entrada' ? AppColors.success : AppColors.secondary,
              titulo: '${r.tipo == 'entrada' ? 'Entrada' : 'Salida'} · ${JpFormato.diaHora(r.fechaHora)}',
              subtitulo: <String>[if (r.matricula != null) r.matricula!, if (r.manual) 'Manual'].join(' · '),
            ),
        ],
      ),
    );
  }
}

/// Documentos del trabajador caducados o próximos a caducar
class JpFichaDocumentos extends StatelessWidget {
  const JpFichaDocumentos({super.key, required this.documentos});

  final List<DocumentoPersonalCaducidadEntity> documentos;

  @override
  Widget build(BuildContext context) {
    if (documentos.isEmpty) {
      return const _Vacio('Ningún documento caduca pronto');
    }
    final DateTime hoy = DateTime.now();
    return AppTarjeta(
      child: Column(
        children: <Widget>[
          for (final DocumentoPersonalCaducidadEntity d in documentos)
            JpFilaAtencion(
              icono: Icons.description_outlined,
              color: (d.fechaCaducidad?.isBefore(hoy) ?? false) ? AppColors.error : AppColors.warning,
              titulo: d.documento,
              subtitulo: d.fechaCaducidad == null ? null : 'Caducidad: ${JpFormato.dia(d.fechaCaducidad!)}',
            ),
        ],
      ),
    );
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      child: Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
    );
  }
}
