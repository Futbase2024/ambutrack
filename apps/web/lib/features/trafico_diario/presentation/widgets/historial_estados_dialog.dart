import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Diálogo con el historial de cambios de estado de un traslado
class HistorialEstadosDialog extends StatelessWidget {
  const HistorialEstadosDialog({required this.pacienteNombre, required this.historial, super.key});

  final String pacienteNombre;
  final List<Map<String, dynamic>> historial;

  /// Carga el historial (con indicador de carga) y lo muestra
  static Future<void> show({
    required BuildContext context,
    required String idTraslado,
    required String pacienteNombre,
  }) async {
    final NavigatorState navigator = Navigator.of(context);
    bool cargando = true;
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const _CargandoHistorial()).ignore();
    try {
      final List<Map<String, dynamic>> historial = await _cargar(idTraslado);
      navigator.pop();
      cargando = false;
      if (!context.mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (_) => HistorialEstadosDialog(pacienteNombre: pacienteNombre, historial: historial),
      );
    } catch (e) {
      debugPrint('❌ Error al obtener historial: $e');
      if (cargando) {
        navigator.pop();
      }
      if (context.mounted) {
        await showResultDialog(
          context: context,
          title: 'Error al cargar el historial',
          message: 'No se pudo obtener el historial de estados del traslado.',
          details: e.toString(),
          type: ResultType.error,
        );
      }
    }
  }

  /// Historial desde Supabase con el nombre del usuario de cada cambio
  static Future<List<Map<String, dynamic>>> _cargar(String idTraslado) async {
    final SupabaseClient db = Supabase.instance.client;
    final List<Map<String, dynamic>> historial = await db
        .from('historial_estados_traslado')
        .select()
        .eq('id_traslado', idTraslado)
        .order('fecha_cambio', ascending: false);
    final Set<String> ids = <String>{
      for (final Map<String, dynamic> h in historial)
        if ((h['id_usuario'] as String?)?.isNotEmpty ?? false) h['id_usuario'] as String,
    };
    if (ids.isEmpty) {
      return historial;
    }
    final List<Map<String, dynamic>> usuarios = await db
        .from('tpersonal')
        .select('id, nombre, apellidos')
        .inFilter('id', ids.toList());
    final Map<String, Map<String, dynamic>> porId = <String, Map<String, dynamic>>{
      for (final Map<String, dynamic> u in usuarios) u['id'] as String: u,
    };
    return <Map<String, dynamic>>[
      for (final Map<String, dynamic> h in historial)
        if (porId.containsKey(h['id_usuario'])) <String, dynamic>{...h, 'usuario': porId[h['id_usuario']]} else h,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: <Widget>[
          const Icon(Icons.history, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Historial de Estados', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
                if (pacienteNombre.isNotEmpty)
                  Text(pacienteNombre, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondaryLight)),
              ],
            ),
          ),
        ],
      ),
      content: SafeArea(
        child: SizedBox(
          width: 500,
          height: 400,
          child: historial.isEmpty
              ? const _HistorialVacio()
              : ListView.separated(
                  itemCount: historial.length,
                  separatorBuilder: (BuildContext context, int index) => const Divider(height: 1),
                  itemBuilder: (BuildContext context, int index) =>
                      _HistorialItem(item: historial[index], esActual: index == 0),
                ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cerrar', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class _CargandoHistorial extends StatelessWidget {
  const _CargandoHistorial();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(),
          const SizedBox(width: 16),
          Text('Cargando historial...', style: GoogleFonts.inter(fontSize: 14)),
        ],
      ),
    );
  }
}

class _HistorialVacio extends StatelessWidget {
  const _HistorialVacio();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(Icons.info_outline, size: 48, color: AppColors.gray300),
          const SizedBox(height: 16),
          Text(
            'No hay historial de estados',
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondaryLight),
          ),
        ],
      ),
    );
  }
}

/// Un cambio de estado: fecha, usuario, estado anterior → nuevo y observaciones
class _HistorialItem extends StatelessWidget {
  const _HistorialItem({required this.item, required this.esActual});

  final Map<String, dynamic> item;
  final bool esActual;

  String get _usuario {
    final Map<String, dynamic>? u = item['usuario'] as Map<String, dynamic>?;
    final String nombre = '${u?['nombre'] ?? ''} ${u?['apellidos'] ?? ''}'.trim();
    return nombre.isEmpty ? 'Usuario desconocido' : nombre;
  }

  String get _fecha {
    final DateTime? f = DateTime.tryParse(item['fecha_cambio'] as String? ?? '');
    if (f == null) {
      return 'Fecha desconocida';
    }
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final String? anterior = item['estado_anterior'] as String?;
    final String nuevo = item['estado_nuevo'] as String? ?? 'desconocido';
    final String? observaciones = item['observaciones'] as String?;
    final Color fechaColor = esActual ? AppColors.primary : AppColors.textSecondaryLight;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: esActual
          ? BoxDecoration(color: AppColors.primary.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(8))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.access_time, size: 14, color: fechaColor),
              const SizedBox(width: 4),
              Text(
                _fecha,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: esActual ? FontWeight.w600 : FontWeight.normal,
                  color: fechaColor,
                ),
              ),
              if (esActual) ...<Widget>[const SizedBox(width: 8), const _BadgeActual()],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondaryLight),
              const SizedBox(width: 4),
              Text(_usuario, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondaryLight)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              _EstadoBadge(estado: anterior),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward, size: 16, color: AppColors.gray400),
              const SizedBox(width: 8),
              _EstadoBadge(estado: nuevo),
            ],
          ),
          if (observaciones != null && observaciones.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.notes, size: 14, color: AppColors.textSecondaryLight),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    observaciones,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BadgeActual extends StatelessWidget {
  const _BadgeActual();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
      child: Text(
        'ACTUAL',
        style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.white),
      ),
    );
  }
}

/// Etiqueta de estado con su color
class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.estado});

  final String? estado;

  static const Map<String, String> _labels = <String, String>{
    'pendiente': 'PENDIENTE',
    'asignado': 'ASIGNADO',
    'enviado': 'ENVIADO',
    'recibido_conductor': 'RECIBIDO',
    'en_origen': 'EN ORIGEN',
    'saliendo_origen': 'EN RUTA',
    'en_transito': 'EN TRÁNSITO',
    'en_destino': 'EN DESTINO',
    'finalizado': 'FINALIZADO',
    'cancelado': 'CANCELADO',
    'no_realizado': 'NO REALIZADO',
  };

  Color get _color {
    switch (estado) {
      case 'cancelado':
      case 'no_realizado':
      case 'finalizado':
        return AppColors.error;
      case 'pendiente':
        return AppColors.info;
      case null:
        return AppColors.gray500;
      default:
        return _labels.containsKey(estado) ? AppColors.success : AppColors.gray500;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? e = estado;
    final String label = e == null ? 'Sin estado' : _labels[e] ?? e.toUpperCase();
    final Color color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
