import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_calculator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_leyenda.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_tabla_acciones.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter/material.dart';

/// Título de sección dentro de los paneles de detalle
class CoberturaSeccionTitulo extends StatelessWidget {
  const CoberturaSeccionTitulo(this.titulo, {this.trailing, super.key});

  final String titulo;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.spacing, bottom: AppSizes.spacingSmall),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              titulo.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.gray500,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Fila "etiqueta · x/y · barra"
class CoberturaFila extends StatelessWidget {
  const CoberturaFila({required this.etiqueta, required this.celda, this.icono, this.diaPlanificado = true, super.key});

  final String etiqueta;
  final CoberturaCelda celda;
  final IconData? icono;
  final bool diaPlanificado;

  @override
  Widget build(BuildContext context) {
    final NivelCobertura n = celda.nivel(diaPlanificado: diaPlanificado);
    final IconData? estado = CoberturaEstilos.icono(n);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          if (icono != null) ...<Widget>[
            Icon(icono, size: 15, color: AppColors.gray500),
            const SizedBox(width: 6),
          ],
          Expanded(
            flex: 5,
            child: Text(
              etiqueta,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.gray800),
            ),
          ),
          Expanded(flex: 3, child: CoberturaBarra(celda: celda, diaPlanificado: diaPlanificado)),
          SizedBox(
            width: 52,
            child: Text(
              '${celda.programado}/${celda.requerido}',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CoberturaEstilos.texto(n)),
            ),
          ),
          SizedBox(
            width: 20,
            child: estado == null ? null : Icon(estado, size: 14, color: CoberturaEstilos.color(n)),
          ),
        ],
      ),
    );
  }
}

/// Personas libres que pueden cubrir un hueco en [fecha]
class CoberturaCandidatos extends StatelessWidget {
  const CoberturaCandidatos({
    required this.periodo,
    required this.fecha,
    this.dotacion,
    this.maximo = 6,
    super.key,
  });

  final CoberturaPeriodo periodo;
  final DateTime fecha;
  final DotacionEntity? dotacion;
  final int maximo;

  @override
  Widget build(BuildContext context) {
    final List<CandidatoHueco> candidatos = CoberturaCalculator.candidatos(periodo, fecha, dotacion: dotacion);
    if (candidatos.isEmpty) {
      return const _TextoVacio('No queda personal libre ese día');
    }
    return Column(
      children: <Widget>[
        for (final CandidatoHueco c in candidatos.take(maximo)) _CandidatoFila(candidato: c, fecha: fecha),
        if (candidatos.length > maximo)
          _TextoVacio('y ${candidatos.length - maximo} personas más disponibles'),
      ],
    );
  }
}

class _CandidatoFila extends StatelessWidget {
  const _CandidatoFila({required this.candidato, required this.fecha});

  final CandidatoHueco candidato;
  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    final PersonalEntity p = candidato.personal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Icon(
            candidato.afin ? Icons.star_rounded : Icons.person_outline,
            size: 16,
            color: candidato.afin ? AppColors.warning : AppColors.gray400,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  p.nombreCompleto.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray800),
                ),
                Text(
                  '${p.categoria ?? 'Sin categoría'} · ${CoberturaEstilos.horas(candidato.horasPeriodo)} en el periodo',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.gray500),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => CuadranteTablaAcciones.crearTurno(context, p, fecha),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Asignar'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Personas ausentes (vacaciones / bajas) en un día
class CoberturaAusentes extends StatelessWidget {
  const CoberturaAusentes({required this.ausencias, required this.personal, super.key});

  final List<PeriodoIndisponibilidad> ausencias;
  final List<PersonalEntity> personal;

  @override
  Widget build(BuildContext context) {
    if (ausencias.isEmpty) {
      return const _TextoVacio('Nadie ausente');
    }
    final Map<String, String> nombres = <String, String>{
      for (final PersonalEntity p in personal) p.id: p.nombreCompleto.toUpperCase(),
    };
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final PeriodoIndisponibilidad a in ausencias)
          CoberturaChip(
            texto: '${nombres[a.idPersonal] ?? 'Personal'} · ${a.motivo}',
            color: a.esVacaciones ? AppColors.info : AppColors.warning,
            icono: a.esVacaciones ? Icons.beach_access_outlined : Icons.medical_services_outlined,
          ),
      ],
    );
  }
}

/// Turnos que no se han podido asociar a ninguna dotación
class CoberturaSinDotacion extends StatelessWidget {
  const CoberturaSinDotacion({required this.turnos, super.key});

  final List<TurnoEntity> turnos;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final TurnoEntity t in turnos)
          CoberturaChip(
            texto: '${t.nombrePersonal.toUpperCase()} · ${t.horaInicio}-${t.horaFin}',
            color: AppColors.warning,
            icono: Icons.link_off,
          ),
      ],
    );
  }
}

/// Chip compacto ajustado al texto
class CoberturaChip extends StatelessWidget {
  const CoberturaChip({required this.texto, required this.color, this.icono, super.key});

  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icono != null) ...<Widget>[
            Icon(icono, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(texto, style: const TextStyle(fontSize: 11, color: AppColors.gray800)),
        ],
      ),
    );
  }
}

class _TextoVacio extends StatelessWidget {
  const _TextoVacio(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(texto, style: const TextStyle(fontSize: 12, color: AppColors.gray500, fontStyle: FontStyle.italic)),
    );
  }
}
