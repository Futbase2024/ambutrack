import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta "Estado de tramitación": línea de tiempo del trámite.
///
/// Solo pinta datos reales: envío (fecha + solicitante) y resolución
/// (fecha + responsable). Mientras está pendiente muestra "En revisión" sin
/// fecha y la resolución en gris, porque no se registra cuándo empieza la revisión.
class HistorialTimelineWidget extends StatefulWidget {
  const HistorialTimelineWidget({
    required this.fechaSolicitud,
    required this.solicitadoPor,
    required this.estado,
    this.fechaAprobacion,
    this.aprobadoPor,
    super.key,
  });

  final DateTime fechaSolicitud;
  final String solicitadoPor;
  final String estado;
  final DateTime? fechaAprobacion;

  /// Id del usuario que resolvió
  final String? aprobadoPor;

  @override
  State<HistorialTimelineWidget> createState() => _HistorialTimelineWidgetState();
}

class _HistorialTimelineWidgetState extends State<HistorialTimelineWidget> {
  static final DateFormat _formato = DateFormat("d MMM yyyy '·' HH:mm", 'es');

  final UsuarioDataSource _usuarios = UsuarioDataSourceFactory.createSupabase();
  String? _nombreResponsable;

  @override
  void initState() {
    super.initState();
    _cargarResponsable();
  }

  Future<void> _cargarResponsable() async {
    final String? id = widget.aprobadoPor;
    if (id == null) return;
    try {
      final UserEntity? usuario = await _usuarios.getById(id);
      if (mounted) setState(() => _nombreResponsable = usuario?.nombreCompleto);
    } catch (e) {
      debugPrint('❌ HistorialTimeline: error al cargar responsable: $e');
    }
  }

  String _detalle(DateTime fecha, String? nombre) {
    final String f = _formato.format(fecha.toLocal());
    return nombre == null || nombre.isEmpty ? f : '$f · ${nombre.toUpperCase()}';
  }

  List<_Paso> _pasos() {
    final _Paso enviada = _Paso(
      titulo: 'Enviada',
      detalle: _detalle(widget.fechaSolicitud, widget.solicitadoPor),
      icono: Icons.check_rounded,
      color: AppColors.success,
    );
    final String estado = widget.estado.toLowerCase();
    if (estado == 'pendiente') {
      return <_Paso>[
        enviada,
        const _Paso(
          titulo: 'En revisión',
          detalle: 'Pendiente de revisar por RR. HH.',
          icono: Icons.hourglass_top_rounded,
          color: AppColors.warning,
        ),
        const _Paso(titulo: 'Aprobada / Rechazada', detalle: 'Pendiente de resolución', icono: Icons.schedule_rounded),
      ];
    }
    final DateTime? fecha = widget.fechaAprobacion;
    final String detalle = fecha != null ? _detalle(fecha, _nombreResponsable) : 'Sin fecha registrada';
    return <_Paso>[enviada, _pasoResolucion(estado, detalle)];
  }

  static _Paso _pasoResolucion(String estado, String detalle) => switch (estado) {
    'aprobada' || 'aprobado' => _Paso(
      titulo: 'Aprobada',
      detalle: detalle,
      icono: Icons.check_rounded,
      color: AppColors.success,
    ),
    'rechazada' || 'rechazado' => _Paso(
      titulo: 'Rechazada',
      detalle: detalle,
      icono: Icons.close_rounded,
      color: AppColors.error,
    ),
    'cancelada' || 'cancelado' => _Paso(
      titulo: 'Cancelada',
      detalle: detalle,
      icono: Icons.block_rounded,
      color: AppColors.gray500,
    ),
    _ => _Paso(titulo: estado, detalle: detalle, icono: Icons.help_outline_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final List<_Paso> pasos = _pasos();
    return AppTarjeta(
      radio: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Estado de tramitación', style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
          const SizedBox(height: 14),
          for (int i = 0; i < pasos.length; i++) _PasoFila(paso: pasos[i], esUltimo: i == pasos.length - 1),
        ],
      ),
    );
  }
}

/// Paso del timeline. Sin [color] = paso futuro (gris, contorno)
class _Paso {
  const _Paso({required this.titulo, required this.detalle, required this.icono, this.color});

  final String titulo;
  final String detalle;
  final IconData icono;
  final Color? color;
}

class _PasoFila extends StatelessWidget {
  const _PasoFila({required this.paso, required this.esUltimo});

  final _Paso paso;
  final bool esUltimo;

  @override
  Widget build(BuildContext context) {
    final bool futuro = paso.color == null;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Column(
            children: <Widget>[
              _PuntoPaso(paso: paso),
              if (!esUltimo) Expanded(child: Container(width: 2, color: AppColors.outline)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 2, bottom: esUltimo ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    paso.titulo,
                    style: AppTextStyles.subtitle.copyWith(
                      color: futuro ? AppColors.onSurfaceMuted : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(paso.detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PuntoPaso extends StatelessWidget {
  const _PuntoPaso({required this.paso});

  final _Paso paso;

  @override
  Widget build(BuildContext context) {
    final Color? color = paso.color;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color ?? AppColors.surfaceSubtle,
        shape: BoxShape.circle,
        border: color == null ? Border.all(color: AppColors.outline) : null,
      ),
      child: Icon(paso.icono, size: 16, color: color == null ? AppColors.onSurfaceMuted : Colors.white),
    );
  }
}
