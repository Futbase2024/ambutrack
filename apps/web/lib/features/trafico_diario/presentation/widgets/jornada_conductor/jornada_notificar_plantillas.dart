import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Prioridad del mensaje: define el título del push y el color del diálogo.
enum PrioridadMensaje {
  normal('Normal', 'Mensaje de tráfico', Icons.chat_bubble_outline, AppColors.primary),
  importante('Importante', 'Aviso importante de tráfico', Icons.priority_high_rounded, AppColors.warning),
  urgente('Urgente', 'URGENTE · Tráfico', Icons.warning_amber_rounded, AppColors.emergency);

  const PrioridadMensaje(this.etiqueta, this.tituloPush, this.icono, this.color);

  final String etiqueta;
  final String tituloPush;
  final IconData icono;
  final Color color;
}

/// Resultado del diálogo: lo que se enviará al móvil del conductor.
class MensajeConductor {
  const MensajeConductor({required this.titulo, required this.mensaje, required this.prioridad});

  final String titulo;
  final String mensaje;
  final PrioridadMensaje prioridad;
}

/// Grupo de mensajes rápidos.
class CategoriaPlantillas {
  const CategoriaPlantillas(this.nombre, this.icono, this.plantillas);

  final String nombre;
  final IconData icono;
  final List<String> plantillas;
}

const List<CategoriaPlantillas> kCategoriasPlantillas = <CategoriaPlantillas>[
  CategoriaPlantillas('Contacto', Icons.phone_in_talk_outlined, <String>[
    'Llama a tráfico cuando puedas',
    'Llama a tráfico lo antes posible',
    'Confirma que has recibido este mensaje',
    'Contacta por radio con tráfico',
  ]),
  CategoriaPlantillas('Servicios', Icons.assignment_outlined, <String>[
    'Revisa la app: hay cambios en tus servicios',
    'Se te ha asignado un nuevo servicio',
    'Se ha anulado uno de tus servicios',
    'El paciente ya está listo para la recogida',
    'El paciente aún no está preparado: espera indicaciones',
    'Prioriza el siguiente servicio: acumula retraso',
  ]),
  CategoriaPlantillas('Ubicación', Icons.location_on_outlined, <String>[
    'Confirma tu posición actual',
    'No recibimos tu ubicación: revisa el GPS de la app',
    'Indica tu hora estimada de llegada',
    'Hay retenciones en tu ruta: busca una alternativa',
  ]),
  CategoriaPlantillas('Vehículo', Icons.airport_shuttle_outlined, <String>[
    'Pasa por la base al terminar el servicio',
    'Reposta el vehículo antes del próximo servicio',
    'Revisa el material sanitario y el oxígeno',
    'Lleva el vehículo a limpieza y desinfección',
    'Pasa por el taller al terminar el turno',
  ]),
  CategoriaPlantillas('Turno', Icons.schedule_outlined, <String>[
    'Completa el checklist del vehículo',
    'Recuerda fichar en la app',
    'Tu turno se amplía: confirma disponibilidad',
    'Puedes finalizar el turno al terminar este servicio',
  ]),
];
