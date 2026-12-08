import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../domain/services/calendario_laboral.dart';

/// Datos de un trámite (vacación o ausencia) preparados para pintar en listas
class TramiteItem {
  const TramiteItem({
    required this.id,
    required this.titulo,
    required this.icono,
    required this.color,
    required this.inicio,
    required this.fin,
    required this.estado,
    required this.esAusencia,
    required this.abrir,
    this.cuentaLaborables = true,
  });

  factory TramiteItem.vacacion(VacacionesEntity v) {
    return TramiteItem(
      id: v.id,
      titulo: 'Vacaciones',
      icono: Icons.beach_access_outlined,
      color: AppColors.primary,
      inicio: v.fechaInicio,
      fin: v.fechaFin,
      estado: v.estado,
      esAusencia: false,
      abrir: (BuildContext context) => context.push('/tramites/vacacion/${v.id}', extra: v),
    );
  }

  /// [cuentaLaborables]: el motivo tiene cupo anual (se cuenta en laborables)
  factory TramiteItem.ausencia(AusenciaEntity a, List<TipoAusenciaEntity> tipos, {bool cuentaLaborables = false}) {
    final TipoAusenciaEntity tipo = tipos.firstWhere(
      (TipoAusenciaEntity t) => t.id == a.idTipoAusencia,
      orElse: () => TipoAusenciaEntity(
        id: '',
        nombre: 'Ausencia',
        requiereAprobacion: true,
        requiereDocumento: false,
        color: '#6B7280',
        activo: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    final (IconData icono, Color color) = estiloTipoAusencia(tipo.nombre);
    return TramiteItem(
      id: a.id,
      titulo: tipo.nombre,
      icono: icono,
      color: color,
      inicio: a.fechaInicio,
      fin: a.fechaFin,
      estado: a.estado.name,
      esAusencia: true,
      cuentaLaborables: cuentaLaborables || tipo.diasAnuales != null,
      abrir: (BuildContext context) => context.push(
        '/tramites/ausencia/${a.id}',
        extra: <String, dynamic>{'ausencia': a, 'tipo': tipo},
      ),
    );
  }

  final String id;
  final String titulo;
  final IconData icono;
  final Color color;
  final DateTime inicio;
  final DateTime fin;
  final String estado;
  final bool esAusencia;
  final bool cuentaLaborables;
  final void Function(BuildContext context) abrir;

  bool get pendiente => estado.toLowerCase() == 'pendiente';

  /// Mismo día con hora de inicio o fin distinta de medianoche
  bool get esHorarioParcial =>
      DateUtils.isSameDay(inicio, fin) && (inicio.hour != 0 || inicio.minute != 0 || fin.hour != 0 || fin.minute != 0);

  /// "14–20 dic 2026" / "11 dic 2026"
  static String periodo(DateTime inicio, DateTime fin) {
    final DateFormat completo = DateFormat('d MMM yyyy', 'es');
    if (DateUtils.isSameDay(inicio, fin)) return completo.format(inicio);
    if (inicio.year == fin.year && inicio.month == fin.month) return '${inicio.day}–${completo.format(fin)}';
    final String desde = inicio.year == fin.year ? DateFormat('d MMM', 'es').format(inicio) : completo.format(inicio);
    return '$desde – ${completo.format(fin)}';
  }

  /// "5 días laborables" / "1 día completo" / "Horario parcial · 09:00–13:00" / "3 días"
  String duracion(CalendarioLaboral calendario) {
    if (esHorarioParcial) {
      final DateFormat h = DateFormat('HH:mm');
      return 'Horario parcial · ${h.format(inicio)}–${h.format(fin)}';
    }
    if (DateUtils.isSameDay(inicio, fin)) return '1 día completo';
    if (cuentaLaborables) {
      final int n = calendario.diasLaborables(inicio, fin);
      return '$n ${n == 1 ? 'día laborable' : 'días laborables'}';
    }
    final int n = DateUtils.dateOnly(fin).difference(DateUtils.dateOnly(inicio)).inDays + 1;
    return '$n ${n == 1 ? 'día' : 'días'}';
  }

  /// Badge del estado (Pendiente ámbar, Aprobada verde, Rechazada rojo)
  AppBadgeEstilo get badge => switch (estado.toLowerCase()) {
        'pendiente' => AppBadgeEstilo.aviso('Pendiente'),
        'aprobada' => AppBadgeEstilo.ok('Aprobada'),
        'rechazada' => AppBadgeEstilo.error('Rechazada'),
        'cancelada' => AppBadgeEstilo.neutro('Cancelada'),
        _ => AppBadgeEstilo.neutro(estado),
      };

  /// Icono y color según el nombre del tipo de ausencia
  static (IconData, Color) estiloTipoAusencia(String nombre) {
    final String n = nombre.toLowerCase();
    if (n.contains('médica') || n.contains('medica')) return (Icons.medical_services_outlined, AppColors.secondary);
    if (n.contains('asuntos')) return (Icons.event_note_outlined, AppColors.primary);
    if (n.contains('vacacion')) return (Icons.beach_access_outlined, AppColors.primary);
    if (n.contains('retribuido') || n.contains('remunerado')) return (Icons.badge_outlined, AppColors.error);
    if (n.contains('personal')) return (Icons.person_outline_rounded, AppColors.secondary);
    if (n.contains('formación') || n.contains('formacion')) return (Icons.school_outlined, AppColors.primary);
    if (n.contains('compensatorio')) return (Icons.event_available_outlined, AppColors.info);
    if (n.contains('maternidad') || n.contains('paternidad')) return (Icons.child_friendly_outlined, AppColors.info);
    return (Icons.event_busy_outlined, AppColors.warning);
  }
}
