import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_elementos.dart';
import 'jp_fichas_jornadas.dart';
import 'jp_formato.dart';
import 'jp_inicio_secciones.dart';

const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

/// Identidad, estado de hoy y contacto del trabajador
class JpFichaContacto extends StatelessWidget {
  const JpFichaContacto({super.key, required this.personal});

  final PersonalEstadoEntity personal;

  @override
  Widget build(BuildContext context) {
    final PersonalEstadoEntity p = personal;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              JpAvatar(nombre: p.nombreCompleto, tamano: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      JpFormato.mayus(p.nombreCompleto),
                      style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
                    ),
                    Text(
                      <String?>[p.categoria, p.base, p.detalle].whereType<String>().join(' · '),
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              JpChipPersonal(estado: p.estado),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outline),
          const SizedBox(height: 8),
          _DatoContacto(etiqueta: 'Teléfono', valor: p.telefono ?? 'Sin teléfono', destacado: p.telefono != null),
          _DatoContacto(etiqueta: 'Email', valor: p.email ?? 'Sin email'),
        ],
      ),
    );
  }
}

class _DatoContacto extends StatelessWidget {
  const _DatoContacto({required this.etiqueta, required this.valor, this.destacado = false});

  final String etiqueta;
  final String valor;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Text(etiqueta, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(
                color: destacado ? AppColors.primary : AppColors.onSurface,
                fontFeatures: _tabulares,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Saldos de días por motivo del año en curso (rejilla de 3)
class JpFichaSaldos extends StatelessWidget {
  const JpFichaSaldos({super.key, required this.saldos});

  final List<SaldoAusenciaEntity> saldos;

  @override
  Widget build(BuildContext context) {
    if (saldos.isEmpty) {
      return const _Vacio('Sin cupos de días configurados');
    }
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.15,
      children: <Widget>[for (final SaldoAusenciaEntity s in saldos) _SaldoCelda(saldo: s)],
    );
  }
}

class _SaldoCelda extends StatelessWidget {
  const _SaldoCelda({required this.saldo});

  final SaldoAusenciaEntity saldo;

  @override
  Widget build(BuildContext context) {
    final SaldoAusenciaEntity s = saldo;
    return Tooltip(
      message: '${s.diasAprobados} aprobados · ${s.diasPendientes} pendientes',
      child: AppTarjeta(
        padding: const EdgeInsets.all(8),
        radio: 8,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              s.diasTotales > 0 ? '${s.diasDisponibles} / ${s.diasTotales}' : '${s.diasDisponibles}',
              style: AppTextStyles.title.copyWith(
                color: s.esVacaciones ? AppColors.primary : AppColors.onSurface,
                fontFeatures: _tabulares,
              ),
            ),
            Text(
              s.nombre,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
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
    return JpListaTarjeta(
      filas: <Widget>[for (final DocumentoPersonalCaducidadEntity d in documentos) _DocumentoFila(documento: d)],
    );
  }
}

class _DocumentoFila extends StatelessWidget {
  const _DocumentoFila({required this.documento});

  final DocumentoPersonalCaducidadEntity documento;

  @override
  Widget build(BuildContext context) {
    final DateTime? cad = documento.fechaCaducidad;
    final int? dias = cad == null ? null : jpDiasHasta(cad);
    final Widget? chip = dias == null
        ? null
        : switch (dias) {
            < 0 => JpChip.tono('Caducado', AppColors.error),
            0 => JpChip.tono('Hoy', AppColors.error),
            1 => JpChip.tono('Mañana', AppColors.warning),
            <= 30 => JpChip.tono('En $dias días', AppColors.warning),
            _ => const JpChip.ok('Al día'),
          };
    return JpFila(
      titulo: documento.documento,
      subtitulo: cad == null ? 'Sin fecha de caducidad' : 'Caduca ${JpFormato.dia(cad)}',
      fin: chip,
    );
  }
}

/// Últimos fichajes del trabajador, agrupados en jornadas entrada–salida
class JpFichaFichajes extends StatelessWidget {
  const JpFichaFichajes({super.key, required this.fichajes});

  final List<RegistroFichajeEntity> fichajes;

  @override
  Widget build(BuildContext context) {
    final List<JpJornada> jornadas = JpJornada.agrupar(fichajes);
    if (jornadas.isEmpty) {
      return const _Vacio('Sin fichajes recientes');
    }
    return JpListaTarjeta(filas: <Widget>[for (final JpJornada j in jornadas) JpJornadaFila(jornada: j)]);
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
