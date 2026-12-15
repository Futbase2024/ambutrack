import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/context_menu/custom_context_menu.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/traslado_detalle_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Acciones de un traslado en la planificación: menú contextual (clic
/// derecho) y diálogo de detalles
class TrasladoRowBuilder {
  const TrasladoRowBuilder({
    required this.serviciosPorTraslado,
    required this.localidadesPorId,
    required this.personalPorId,
    required this.localidadesPorNombreHospital,
    required this.trasladosSeleccionados,
    required this.context,
    this.onDesasignarConductor,
    this.onDesasignarConductorMasivoRequested,
    this.onEditarServicio,
    this.onAsignarConductorRequested,
    this.onAsignarConductorMasivoRequested,
    this.onModificarHora,
    this.onCancelarTraslado,
    this.onVerHistorial,
    this.onReactivarTraslado,
  });

  final Map<String, ServicioEntity> serviciosPorTraslado;
  final Map<String, String> localidadesPorId;
  final Map<String, String> personalPorId;
  final Map<String, String> localidadesPorNombreHospital;
  final Set<String> trasladosSeleccionados;
  final BuildContext context;

  /// Callback para desasignar conductor de un traslado individual
  final void Function(String idTraslado)? onDesasignarConductor;

  /// Callback para desasignar conductor de múltiples traslados
  /// Se usa cuando hay múltiples filas seleccionadas
  final VoidCallback? onDesasignarConductorMasivoRequested;

  /// Callback para editar un servicio
  final void Function(ServicioEntity servicio)? onEditarServicio;

  /// Callback para solicitar asignación de conductor a un traslado individual
  /// Recibe el ID del traslado y el nombre del paciente para mostrar contexto
  final void Function(String idTraslado, String pacienteNombre)? onAsignarConductorRequested;

  /// Callback para solicitar asignación masiva de conductor a múltiples traslados
  /// Se usa cuando hay múltiples filas seleccionadas
  final VoidCallback? onAsignarConductorMasivoRequested;

  /// Callback para modificar la hora programada de un traslado
  /// Recibe el ID del traslado, la hora actual y el nombre del paciente
  final void Function(String idTraslado, DateTime? horaActual, String pacienteNombre)? onModificarHora;

  /// Callback para cancelar un traslado
  /// Recibe el ID del traslado, hora programada, origen y destino para mostrar contexto
  final void Function(
    String idTraslado,
    String pacienteNombre,
    DateTime? horaProgramada,
    String origen,
    String destino,
  )? onCancelarTraslado;

  /// Callback para ver el historial de estados de un traslado
  /// Recibe el ID del traslado y el nombre del paciente para mostrar contexto
  final void Function(String idTraslado, String pacienteNombre)? onVerHistorial;

  /// Callback para reactivar un traslado cancelado o anulado
  final void Function(TrasladoEntity traslado)? onReactivarTraslado;

  /// Estados cerrados por cancelación: no admiten asignar ni modificar hora
  static const Set<String> _estadosCancelados = <String>{
    'cancelado',
    'anulado',
    'no_realizado',
    'suspendido',
  };

  /// Opciones del menú contextual (clic derecho) de un traslado
  List<ContextMenuOption> contextMenuOptions(TrasladoEntity traslado) {
    final ServicioEntity? servicio = serviciosPorTraslado[traslado.id];
    final bool tieneServicio = servicio != null;
    final bool tieneHoraProgramada = traslado.horaProgramada != null;
    final EstadoTraslado? estadoEnum = EstadoTraslado.fromValue(traslado.estado);
    final bool estaPendiente = estadoEnum == EstadoTraslado.pendiente;
    // Un traslado tiene conductor asignado si idConductor no es null
    // Esto cubre estados: asignado, enviado, recibido_conductor, en_origen, etc.
    final bool tieneConductorAsignado = traslado.idConductor != null;
    // Un traslado finalizado no puede ser desasignado
    final bool estaFinalizado = estadoEnum == EstadoTraslado.finalizado;
    final bool estaCancelado = _estadosCancelados.contains(traslado.estado);
    final bool reactivable = estaCancelado && traslado.estado != 'suspendido';

    return <ContextMenuOption>[
      ContextMenuOption(
        label: 'Ver detalles',
        emoji: '📋',
        onTap: () {
          debugPrint('📋 Ver detalles de traslado: ${traslado.id}');
          mostrarDetalles(traslado);
        },
      ),
      if (tieneServicio)
        ContextMenuOption(
          label: 'Editar servicio',
          emoji: '✏️',
          onTap: () {
            debugPrint('✏️ Editar servicio: ${servicio.id}');
            if (onEditarServicio != null) {
              onEditarServicio!(servicio);
            }
          },
        ),
      // Si tiene conductor asignado y NO está finalizado → Desasignar
      // Si no tiene conductor → Asignar
      // Si está finalizado → No mostrar opción de desasignar
      if (tieneConductorAsignado && !estaFinalizado && !estaCancelado)
        ContextMenuOption(
          label: 'Desasignar conductor',
          emoji: '🚫',
          onTap: () {
            // Verificar si hay múltiples traslados seleccionados
            // Si el traslado actual está en la selección y hay más de 1, usar desasignación masiva
            final bool usarDesasignacionMasiva = trasladosSeleccionados.length > 1 &&
                trasladosSeleccionados.contains(traslado.id);

            if (usarDesasignacionMasiva) {
              debugPrint('🚫🚫 Desasignar conductor de ${trasladosSeleccionados.length} traslados seleccionados');
              debugPrint('   - IDs seleccionados: $trasladosSeleccionados');
              if (onDesasignarConductorMasivoRequested != null) {
                onDesasignarConductorMasivoRequested!();
              }
            } else {
              debugPrint('🚫 Desasignar conductor de traslado: ${traslado.id}');
              debugPrint('   - Conductor actual: ${traslado.idConductor ?? "N/A"}');
              debugPrint('   - Vehículo actual: ${traslado.idVehiculo ?? "N/A"}');
              // Llamar al callback de desasignación si está disponible
              if (onDesasignarConductor != null) {
                onDesasignarConductor!(traslado.id);
              }
            }
          },
        ),
      // Solo mostrar "Asignar conductor" si NO tiene conductor asignado
      if (!tieneConductorAsignado && !estaCancelado)
        ContextMenuOption(
          label: 'Asignar conductor',
          emoji: '🚗',
          onTap: () {
            // Verificar si hay múltiples traslados seleccionados
            // Si el traslado actual está en la selección y hay más de 1, usar asignación masiva
            final bool usarAsignacionMasiva = trasladosSeleccionados.length > 1 &&
                trasladosSeleccionados.contains(traslado.id);

            if (usarAsignacionMasiva) {
              debugPrint('🚗🚗 Asignar conductor a ${trasladosSeleccionados.length} traslados seleccionados');
              debugPrint('   - IDs seleccionados: $trasladosSeleccionados');
              if (onAsignarConductorMasivoRequested != null) {
                onAsignarConductorMasivoRequested!();
              }
            } else {
              debugPrint('🚗 Asignar conductor a traslado: ${traslado.id}');
              final String estadoLabel =
                  EstadoTraslado.fromValue(traslado.estado)?.label ?? traslado.estado ?? 'Desconocido';
              debugPrint('   - Estado actual: $estadoLabel');
              _solicitarAsignacionConductor(traslado, servicio);
            }
          },
        ),
      // Solo mostrar "Modificar hora" si NO está finalizado
      if (tieneHoraProgramada && !estaFinalizado && !estaCancelado)
        ContextMenuOption(
          label: 'Modificar hora',
          emoji: '🕐',
          onTap: () {
            debugPrint('⏰ Modificar hora de traslado: ${traslado.id}');
            // Usar paciente del servicio
            final PacienteEntity? pacienteLocal = servicio?.paciente;
            final String pacienteNombreLocal = pacienteLocal != null
                ? '${pacienteLocal.nombre} ${pacienteLocal.primerApellido}'
                : '';
            if (onModificarHora != null && traslado.horaProgramada != null) {
              onModificarHora!(traslado.id, traslado.horaProgramada!, pacienteNombreLocal);
            }
          },
        ),
      if (estaPendiente)
        ContextMenuOption(
          label: 'Cancelar traslado',
          emoji: '❌',
          onTap: () {
            debugPrint('❌ Cancelar traslado: ${traslado.id}');
            // Usar paciente del servicio
            final PacienteEntity? pacienteLocal = servicio?.paciente;
            final String pacienteNombreLocal = pacienteLocal != null
                ? '${pacienteLocal.nombre} ${pacienteLocal.primerApellido}'
                : '';
            final String origen = traslado.tipoOrigen == 'centro_hospitalario'
                ? (traslado.origen ?? 'Hospital')
                : 'Domicilio';
            final String destino = traslado.tipoDestino == 'centro_hospitalario'
                ? (traslado.destino ?? 'Hospital')
                : 'Domicilio';
            if (onCancelarTraslado != null && traslado.horaProgramada != null) {
              onCancelarTraslado!(traslado.id, pacienteNombreLocal, traslado.horaProgramada!, origen, destino);
            }
          },
        ),
      if (reactivable && onReactivarTraslado != null)
        ContextMenuOption(
          label: 'Reactivar traslado',
          emoji: '♻️',
          onTap: () => onReactivarTraslado!(traslado),
        ),
      // Ver historial de estados - siempre disponible
      ContextMenuOption(
        label: 'Ver historial',
        emoji: '📜',
        onTap: () {
          debugPrint('📜 Ver historial de traslado: ${traslado.id}');
          // Usar paciente del servicio
          final PacienteEntity? pacienteLocal = servicio?.paciente;
          final String pacienteNombreLocal = pacienteLocal != null
              ? '${pacienteLocal.nombre} ${pacienteLocal.primerApellido}'
              : '';
          if (onVerHistorial != null) {
            onVerHistorial!(traslado.id, pacienteNombreLocal);
          }
        },
      ),
    ];
  }

  /// Muestra un dialog con los detalles completos del traslado (diseño profesional con secciones)
  void mostrarDetalles(TrasladoEntity traslado) {
    TrasladoDetalleDialog.show(
      context: context,
      traslado: traslado,
      servicio: serviciosPorTraslado[traslado.id],
      localidadesPorId: localidadesPorId,
      personalPorId: personalPorId,
      localidadesPorNombreHospital: localidadesPorNombreHospital,
      onEditarServicio: onEditarServicio,
    );
  }

  /// Solicita asignación de conductor para un traslado individual
  void _solicitarAsignacionConductor(TrasladoEntity traslado, ServicioEntity? servicio) {
    // Usar paciente del servicio
    final PacienteEntity? paciente = servicio?.paciente;
    final String segundoApellido = paciente?.segundoApellido != null ? ' ${paciente!.segundoApellido}' : '';
    final String pacienteNombre =
        paciente != null ? '${paciente.nombre} ${paciente.primerApellido}$segundoApellido' : '';

    if (onAsignarConductorRequested != null) {
      onAsignarConductorRequested!(traslado.id, pacienteNombre);
    }
  }
}
