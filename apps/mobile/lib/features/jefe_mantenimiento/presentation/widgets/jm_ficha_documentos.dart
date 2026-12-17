import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import 'jm_abrir_documento.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Documentos del vehículo (seguros, permisos, licencias...) con su estado y archivos
class JmDocumentosSeccion extends StatelessWidget {
  const JmDocumentosSeccion({super.key, required this.documentos});

  final List<DocumentacionVehiculoEntity> documentos;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloqueTarjeta(
      titulo: 'Documentos del vehículo',
      child: documentos.isEmpty
          ? const JefaturaVacio('Este vehículo no tiene documentación registrada.')
          : Column(
              children: <Widget>[
                for (int i = 0; i < documentos.length; i++) ...<Widget>[
                  if (i > 0) const JefaturaDivisor(),
                  _FilaDocumento(documento: documentos[i]),
                ],
              ],
            ),
    );
  }
}

class _FilaDocumento extends StatelessWidget {
  const _FilaDocumento({required this.documento});

  final DocumentacionVehiculoEntity documento;

  @override
  Widget build(BuildContext context) {
    final DocumentacionVehiculoEntity d = documento;
    final String detalle = <String>[
      d.compania,
      if (d.numeroPoliza.trim().isNotEmpty) 'Nº ${d.numeroPoliza}',
    ].where((String s) => s.trim().isNotEmpty).join(' · ');
    final List<String> archivos = <String>[
      ?d.documentoUrl,
      ?d.documentoUrl2,
    ].where((String u) => u.trim().isNotEmpty).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  d.tipoDocumentoNombre ?? 'Documento',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              IntrinsicWidth(child: AppBadgeEstado(estilo: estiloVencimiento(d.fechaVencimiento.toLocal()))),
            ],
          ),
          if (detalle.isNotEmpty) Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          Text(
            'Válido hasta ${_fecha.format(d.fechaVencimiento.toLocal())}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
          if (archivos.isNotEmpty)
            Wrap(
              spacing: 4,
              children: <Widget>[
                for (int i = 0; i < archivos.length; i++)
                  JmBotonVerDocumento(
                    url: archivos[i],
                    texto: archivos.length > 1 ? 'Archivo ${i + 1}' : 'Ver archivo',
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Historial de ITV y revisiones: fecha, tipo, resultado, vencimiento y certificado
class JmItvHistorialSeccion extends StatelessWidget {
  const JmItvHistorialSeccion({super.key, required this.revisiones});

  final List<ItvRevisionEntity> revisiones;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloqueTarjeta(
      titulo: 'Historial de ITV y revisiones',
      child: revisiones.isEmpty
          ? const JefaturaVacio('Sin ITV ni revisiones registradas.')
          : Column(
              children: <Widget>[
                for (int i = 0; i < revisiones.length; i++) ...<Widget>[
                  if (i > 0) const JefaturaDivisor(),
                  _FilaItv(revision: revisiones[i]),
                ],
              ],
            ),
    );
  }
}

class _FilaItv extends StatelessWidget {
  const _FilaItv({required this.revision});

  final ItvRevisionEntity revision;

  AppBadgeEstilo get _estilo => switch (revision.resultado) {
    ResultadoItvRevision.favorable => AppBadgeEstilo.ok('Favorable'),
    ResultadoItvRevision.desfavorable => AppBadgeEstilo.aviso('Desfavorable'),
    ResultadoItvRevision.negativo => AppBadgeEstilo.error('Negativo'),
    ResultadoItvRevision.pendiente => AppBadgeEstilo.neutro('Pendiente'),
  };

  @override
  Widget build(BuildContext context) {
    final ItvRevisionEntity r = revision;
    final NumberFormat km = NumberFormat.decimalPattern('es');
    final DateTime? vence = r.fechaVencimiento;
    final String detalle = <String>[
      if ((r.taller ?? '').trim().isNotEmpty) r.taller!,
      if (r.kmVehiculo > 0) '${km.format(r.kmVehiculo.round())} km',
      if (vence != null) 'Vence ${_fecha.format(vence.toLocal())}',
    ].join(' · ');
    final String? certificado = r.certificadoUrl;
    final String? informe = r.informeUrl;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${_fecha.format(r.fecha.toLocal())} · ${r.tipo.displayName}',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              IntrinsicWidth(child: AppBadgeEstado(estilo: _estilo)),
            ],
          ),
          if (detalle.isNotEmpty) Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          if ((r.observaciones ?? '').trim().isNotEmpty)
            Text(r.observaciones!, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          if ((certificado ?? '').isNotEmpty || (informe ?? '').isNotEmpty)
            Wrap(
              spacing: 4,
              children: <Widget>[
                if ((certificado ?? '').isNotEmpty) JmBotonVerDocumento(url: certificado!, texto: 'Certificado'),
                if ((informe ?? '').isNotEmpty) JmBotonVerDocumento(url: informe!, texto: 'Informe'),
              ],
            ),
        ],
      ),
    );
  }
}
