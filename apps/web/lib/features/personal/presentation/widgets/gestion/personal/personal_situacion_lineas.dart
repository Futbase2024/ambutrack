import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/gestion/ausencia_gestion_columns.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/situacion_personal.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/situacion_personal_cubit.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Formatos de fecha del resumen de situación
abstract final class SituacionFechas {
  static final DateFormat _fmt = DateFormat('dd/MM/yyyy');

  static String dia(DateTime d) => _fmt.format(d);

  static String rango(DateTime desde, DateTime hasta) => desde == hasta ? dia(desde) : '${dia(desde)} – ${dia(hasta)}';

  /// Rango de una ausencia; si no tiene fecha de fin: "desde 02/12/2026, hasta el alta"
  static String rangoAusencia(AusenciaEntity a) =>
      a.finIndefinido ? 'desde ${dia(a.fechaInicio)}, hasta el alta' : rango(a.fechaInicio, a.fechaFin);
}

/// Línea del resumen: icono de color, título opcional y texto
class SituacionLinea extends StatelessWidget {
  const SituacionLinea({required this.icon, required this.color, required this.texto, this.titulo, super.key});

  final IconData icon;
  final Color color;
  final String? titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          if (titulo != null)
            SizedBox(
              width: 90,
              child: Text(titulo!, style: const TextStyle(fontSize: 12.5, color: AppColors.gray500)),
            ),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.gray900),
            ),
          ),
        ],
      ),
    );
  }
}

/// Qué le pasa hoy: disponible, ausencia en curso o baja en la empresa
class SituacionHoyLinea extends StatelessWidget {
  const SituacionHoyLinea({required this.persona, required this.estado, super.key});

  final PersonalEntity persona;
  final SituacionPersonalState estado;

  @override
  Widget build(BuildContext context) {
    if (!persona.activo) {
      final DateTime? fecha = persona.fechaBajaEmpresa;
      final String motivo = persona.motivoBajaEmpresa?.label ?? 'motivo sin indicar';
      return SituacionLinea(
        icon: Icons.person_off_outlined,
        color: AppColors.gray500,
        titulo: 'Hoy',
        texto: fecha == null
            ? 'Ya no trabaja en la empresa ($motivo)'
            : 'Ya no trabaja en la empresa (salida el ${SituacionFechas.dia(fecha)}, $motivo)',
      );
    }
    final AusenciaEntity? a = estado.actual;
    if (a == null) {
      return const SituacionLinea(
        icon: Icons.check_circle_outline,
        color: AppColors.success,
        titulo: 'Hoy',
        texto: 'Disponible',
      );
    }
    final TipoAusenciaEntity? tipo = estado.tipos[a.idTipoAusencia];
    final String pendiente = a.estado == EstadoAusencia.pendiente ? ' (pendiente de aprobar)' : '';
    return SituacionLinea(
      icon: Icons.event_busy_outlined,
      color: a.estado == EstadoAusencia.pendiente ? AppColors.warning : tipoAusenciaColor(tipo),
      titulo: 'Hoy',
      texto: '${tipo?.nombre ?? 'Ausente'} · ${SituacionFechas.rangoAusencia(a)}$pendiente',
    );
  }
}

/// Días de vacaciones que le quedan este año
class SituacionVacacionesLinea extends StatelessWidget {
  const SituacionVacacionesLinea({required this.saldo, super.key});

  final SaldoAusenciaEntity? saldo;

  @override
  Widget build(BuildContext context) {
    final SaldoAusenciaEntity? s = saldo;
    if (s == null) {
      return const SituacionLinea(
        icon: Icons.beach_access_outlined,
        color: AppColors.gray400,
        titulo: 'Vacaciones',
        texto: 'Sin cupo configurado',
      );
    }
    final String pendientes = s.diasPendientes > 0 ? ' · ${s.diasPendientes} pendientes de aprobar' : '';
    return SituacionLinea(
      icon: Icons.beach_access_outlined,
      color: s.diasDisponibles > 0 ? AppColors.success : AppColors.warning,
      titulo: 'Vacaciones',
      texto: 'Le quedan ${s.diasDisponibles} de ${s.diasTotales} días (${DateTime.now().year})$pendientes',
    );
  }
}

/// Fin de contrato con aviso si vence pronto o ya venció
class SituacionContratoLinea extends StatelessWidget {
  const SituacionContratoLinea({required this.persona, super.key});

  final PersonalEntity persona;

  @override
  Widget build(BuildContext context) {
    final DateTime? fin = persona.fechaFinContrato;
    final int? dias = SituacionPersonal.diasHastaFinContrato(persona, DateTime.now());
    if (fin == null || dias == null) {
      return const SituacionLinea(
        icon: Icons.description_outlined,
        color: AppColors.gray400,
        titulo: 'Contrato',
        texto: 'Sin fecha de fin',
      );
    }
    final String cuando = dias < 0 ? 'vencido hace ${-dias} días' : (dias == 0 ? 'vence hoy' : 'vence en $dias días');
    final Color color = dias < 0
        ? AppColors.error
        : (dias <= SituacionPersonal.diasAvisoContrato ? AppColors.warning : AppColors.success);
    return SituacionLinea(
      icon: Icons.description_outlined,
      color: color,
      titulo: 'Contrato',
      texto: 'Fin ${SituacionFechas.dia(fin)} · $cuando',
    );
  }
}

/// Documentos (carnet, titulación TES…) caducados o a punto de caducar
class SituacionDocumentosLineas extends StatelessWidget {
  const SituacionDocumentosLineas({required this.documentos, super.key});

  final List<DocumentoPersonalEntity> documentos;

  @override
  Widget build(BuildContext context) {
    if (documentos.isEmpty) {
      return const SituacionLinea(
        icon: Icons.verified_outlined,
        color: AppColors.success,
        titulo: 'Documentos',
        texto: 'Ninguno caducado ni por caducar',
      );
    }
    final DateTime hoy = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DocumentoPersonalEntity d in documentos)
          SituacionLinea(
            icon: Icons.warning_amber_rounded,
            color: d.estado(hoy) == EstadoDocumentoPersonal.caducado ? AppColors.error : AppColors.warning,
            titulo: 'Documentos',
            texto:
                '${d.descripcion} · '
                '${d.estado(hoy) == EstadoDocumentoPersonal.caducado ? 'caducó' : 'caduca'} '
                '${SituacionFechas.dia(d.fechaCaducidad!)}',
          ),
      ],
    );
  }
}
