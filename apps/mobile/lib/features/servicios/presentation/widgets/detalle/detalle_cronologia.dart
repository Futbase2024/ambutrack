import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../cubit/traslado_cronologia_cubit.dart';
import '../estado_traslado_ui.dart';
import 'detalle_seccion.dart';

/// Cronología del traslado: qué se ha hecho con el servicio y cuándo
/// (asignación, envío, recepción, llegadas, cancelaciones...).
///
/// No se pinta si aún no hay cambios registrados o no se pudieron cargar.
class DetalleCronologia extends StatelessWidget {
  const DetalleCronologia({super.key});

  @override
  Widget build(BuildContext context) {
    final List<HistorialEstadoEntity> historial = context.watch<TrasladoCronologiaCubit>().state;
    if (historial.isEmpty) return const SizedBox.shrink();
    return DetalleSeccion(
      icon: Icons.history,
      titulo: 'Cronología',
      child: Column(
        children: <Widget>[
          for (int i = 0; i < historial.length; i++)
            _Hito(cambio: historial[i], ultimo: i == historial.length - 1),
        ],
      ),
    );
  }
}

/// Un cambio de estado: hora/día a la izquierda, punto y línea, estado y nota
class _Hito extends StatelessWidget {
  const _Hito({required this.cambio, required this.ultimo});

  final HistorialEstadoEntity cambio;
  final bool ultimo;

  static final DateFormat _hora = DateFormat('HH:mm');
  static final DateFormat _dia = DateFormat('dd/MM');

  /// "Recibido por Conductor" → "Recibido por conductor"
  static String etiqueta(String valor) {
    final String s = EstadoTraslado.fromValue(valor)?.label ?? valor.replaceAll('_', ' ');
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(cambio.estadoNuevo);
    final Color color = estado?.color ?? AppColors.onSurfaceMuted;
    final String? nota = cambio.observaciones?.trim();
    // Nombre guardado por el trigger al hacer el cambio (null = proceso automático)
    final String? autor = cambio.usuarioNombre?.trim();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 44,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(_hora.format(cambio.fechaCambio), style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                Text(
                  _dia.format(cambio.fechaCambio),
                  style: AppTextStyles.overline.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          _Linea(color: color, ultimo: ultimo),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: ultimo ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(etiqueta(cambio.estadoNuevo), style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                  if (autor != null && autor.isNotEmpty)
                    Text(
                      autor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  if (nota != null && nota.isNotEmpty)
                    Text(nota, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Punto del color del estado y línea vertical hasta el siguiente hito
class _Linea extends StatelessWidget {
  const _Linea({required this.color, required this.ultimo});

  final Color color;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 5),
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          if (!ultimo) Expanded(child: Container(width: 2, color: AppColors.outline)),
        ],
      ),
    );
  }
}
