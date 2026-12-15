import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/horarios/presentation/widgets/gestion/fichajes/fichajes_gestion_columns.dart';
import 'package:ambutrack_web/features/personal/horarios/presentation/widgets/gestion/inicios_turno/inicios_turno_gestion_columns.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Salida declarada (olvido de fichaje) pendiente de revisar por coordinación
bool esSalidaPendiente(InicioTurnoEntity i) => i.salidaEstado == EstadoSalidaDeclarada.pendiente;

final DateFormat _hora = DateFormat('HH:mm');

/// "14:55 (cierre 18:55)" o vacío si no se declaró salida
String salidaDeclaradaTexto(InicioTurnoEntity i) {
  final DateTime? declarada = i.horaSalidaDeclarada;
  if (declarada == null) {
    return GestionFormatters.vacio;
  }
  final DateTime? cierre = i.finTurnoAt;
  final String base = _hora.format(declarada.toLocal());
  return cierre == null ? base : '$base (cierre ${_hora.format(cierre.toLocal())})';
}

Color salidaEstadoColor(EstadoSalidaDeclarada e) => switch (e) {
      EstadoSalidaDeclarada.pendiente => AppColors.warning,
      EstadoSalidaDeclarada.aceptada => AppColors.success,
      EstadoSalidaDeclarada.rechazada => AppColors.error,
    };

/// Badge del estado de revisión de la salida declarada
class InicioSalidaBadge extends StatelessWidget {
  const InicioSalidaBadge({required this.inicio, this.inCell = true, super.key});

  final InicioTurnoEntity inicio;
  final bool inCell;

  @override
  Widget build(BuildContext context) {
    final EstadoSalidaDeclarada? e = inicio.salidaEstado;
    if (e == null) {
      return const FichajeCellText(GestionFormatters.vacio);
    }
    return InicioTurnoBadge(
      label: 'Salida ${_hora.format(inicio.horaSalidaDeclarada!.toLocal())} · ${e.label.toLowerCase()}',
      color: salidaEstadoColor(e),
      inCell: inCell,
    );
  }
}

/// Columna "Salida declarada" de la rejilla de inicios de turno
final GestionColumn<InicioTurnoEntity> salidaDeclaradaColumn = GestionColumn<InicioTurnoEntity>(
  label: 'Salida declarada',
  width: 190,
  filterValue: (InicioTurnoEntity i) => i.salidaEstado?.label ?? '',
  filterKind: GestionFilterKind.lista,
  sortValue: (InicioTurnoEntity i) => i.salidaEstado?.index ?? -1,
  cell: (InicioTurnoEntity i) => InicioSalidaBadge(inicio: i),
);
