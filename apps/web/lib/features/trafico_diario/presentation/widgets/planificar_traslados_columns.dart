import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/context_menu/custom_context_menu.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/widgets/common/traslado_gestion_helpers.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_tipo_selector.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslados_cells.dart';
import 'package:flutter/material.dart';

int _minutos(DateTime? d) => d == null ? 99999 : d.toLocal().hour * 60 + d.toLocal().minute;

String _hora(DateTime? d) => horaPlanificacion(d);

/// Columnas de la rejilla de "Planificar Servicios".
///
/// Las columnas de texto son flexibles con un ancho mínimo: se reparten el
/// ancho disponible y, si no caben, la rejilla se desplaza en horizontal.
/// Cada celda abre el menú contextual del traslado con el botón derecho.
///
/// Columnas opcionales (ocultas de inicio, se activan en "#" → Columnas…):
/// "Recorrido" (repite localidades y destino) y los requisitos por separado
/// (por defecto van juntos en "Necesidades").
List<GestionColumn<TrasladoEntity>> planificarTrasladosColumns({
  required PlanificarTrasladoValores valores,
  required PlanificacionAnalisis analisis,
  required List<ContextMenuOption> Function(TrasladoEntity t) menu,
}) {
  GestionColumn<TrasladoEntity> texto(
    String label,
    String Function(TrasladoEntity t) valor, {
    double minWidth = 90,
    bool bold = false,
    bool hidden = false,
    String? short,
  }) {
    return GestionColumn<TrasladoEntity>(
      label: label,
      shortLabel: short,
      // flex proporcional al mínimo: la rejilla reparte el ancho por flex, así
      // ninguna columna queda por debajo de su mínimo cuando la rejilla cabe
      flex: minWidth ~/ 10,
      minWidth: minWidth,
      hiddenByDefault: hidden,
      sortValue: valor,
      filterValue: valor,
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        child: TrasladoCellText(GestionFormatters.texto(valor(t)), bold: bold),
      ),
    );
  }

  GestionColumn<TrasladoEntity> requisito(String label, IconData icon, bool? Function(TrasladoEntity t) valor) {
    return GestionColumn<TrasladoEntity>(
      label: label,
      width: 40,
      headerIcon: icon,
      headerIconOnly: true,
      hiddenByDefault: true,
      alignment: Alignment.center,
      // Sin ordenación: en 40px solo cabe el icono de la cabecera
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        alignment: Alignment.center,
        child: (valor(t) ?? false)
            ? const Icon(Icons.check_circle, size: 16, color: AppColors.success)
            : const SizedBox.shrink(),
      ),
    );
  }

  GestionColumn<TrasladoEntity> hito(String label, DateTime? Function(TrasladoEntity t) valor) {
    return GestionColumn<TrasladoEntity>(
      label: label,
      width: 52,
      alignment: Alignment.center,
      sortValue: (TrasladoEntity t) => _minutos(valor(t)),
      filterValue: (TrasladoEntity t) => _hora(valor(t)),
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        alignment: Alignment.center,
        child: TrasladoCellText(GestionFormatters.texto(_hora(valor(t)))),
      ),
    );
  }

  return <GestionColumn<TrasladoEntity>>[
    GestionColumn<TrasladoEntity>(
      label: kColumnaTipoTraslado,
      // Título + flecha de orden + embudo de filtro (con menos ancho se oculta el embudo)
      width: 84,
      alignment: Alignment.center,
      sortValue: valores.tipo,
      filterValue: valores.tipo,
      filterKind: GestionFilterKind.lista,
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        alignment: Alignment.center,
        child: PlanificarTipoCell(ida: valores.esIda(t), tipo: valores.tipo(t), pareja: analisis.pareja[t.id]),
      ),
    ),
    GestionColumn<TrasladoEntity>(
      label: 'Hora',
      // Hora + reloj de urgencia + flecha de orden + embudo
      width: 72,
      alignment: Alignment.center,
      sortValue: (TrasladoEntity t) => _minutos(t.horaProgramada),
      filterValue: (TrasladoEntity t) => _hora(t.horaProgramada),
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        alignment: Alignment.center,
        child: PlanificarHoraCell(hora: _hora(t.horaProgramada), urgencia: analisis.urgencia(t)),
      ),
    ),
    texto('Paciente', valores.paciente, minWidth: 140, bold: true),
    // Centro si es hospital, localidad si es domicilio: "BARBATE → H. PTO. REAL"
    texto('Recorrido', valores.recorrido, minWidth: 200, hidden: true),
    texto('Dom. Origen', valores.domicilioOrigen, minWidth: 120, short: 'Dom. Orig'),
    texto('Loc. Origen', valores.localidadOrigen, minWidth: 84, short: 'Loc. Orig'),
    texto('Origen', valores.origen, minWidth: 84),
    texto('Dom. Destino', valores.domicilioDestino, minWidth: 120, short: 'Dom. Dest'),
    texto('Loc. Destino', valores.localidadDestino, minWidth: 84, short: 'Loc. Dest'),
    texto('Destino', valores.destino, minWidth: 84),
    texto('Terapia', valores.terapia, minWidth: 84),
    GestionColumn<TrasladoEntity>(
      label: 'Estado',
      width: 112,
      sortValue: (TrasladoEntity t) => TrasladoGestion.todosLosEstados.indexOf(t.estado ?? ''),
      filterValue: (TrasladoEntity t) => TrasladoGestion.estadoLabel(t.estado),
      filterKind: GestionFilterKind.lista,
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        child: TrasladoEstadoDot(estado: t.estado),
      ),
    ),
    GestionColumn<TrasladoEntity>(
      label: 'Conductor',
      flex: 11,
      minWidth: 120,
      sortValue: valores.conductor,
      filterValue: valores.conductor,
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        child: PlanificarConductorCell(
          nombre: valores.conductor(t),
          avisos: analisis.conflictos[t.id] ?? const <String>[],
        ),
      ),
    ),
    GestionColumn<TrasladoEntity>(
      label: 'Necesidades',
      // Caben los 4 iconos (silla, camilla, ayuda, acompañante)
      width: 100,
      headerIcon: Icons.medical_information_outlined,
      headerIconOnly: true,
      sortValue: PlanificarNecesidadesCell.texto,
      filterValue: PlanificarNecesidadesCell.texto,
      cell: (TrasladoEntity t) => PlanificarMenuCell(
        options: menu(t),
        child: PlanificarNecesidadesCell(traslado: t),
      ),
    ),
    requisito('Silla de ruedas', Icons.accessible, (TrasladoEntity t) => t.requiereSillaRuedas),
    requisito('Camilla', Icons.airline_seat_flat, (TrasladoEntity t) => t.requiereCamilla),
    requisito('Ayuda', Icons.back_hand_outlined, (TrasladoEntity t) => t.requiereAyuda),
    requisito('Acompañante', Icons.people_outline, (TrasladoEntity t) => t.requiereAcompanante),
    texto('Matrícula', valores.matricula, minWidth: 76, short: 'Matríc.'),
    hito('H. Env', (TrasladoEntity t) => t.fechaEnviado),
    hito('H. Rec', (TrasladoEntity t) => t.fechaRecibidoConductor),
    hito('H. Org', (TrasladoEntity t) => t.fechaEnOrigen),
    hito('H. Sal', (TrasladoEntity t) => t.fechaSaliendoOrigen),
    hito('H. Dst', (TrasladoEntity t) => t.fechaEnDestino),
    hito('H. Fin', (TrasladoEntity t) => t.fechaFinalizado),
  ];
}
