import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../servicios/presentation/widgets/card/servicio_ruta_info.dart';
import '../../../servicios/presentation/widgets/estado_traslado_ui.dart';
import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import '../../../servicios/presentation/widgets/tipo_traslado_ui.dart';
import 'home_servicio_card.dart';

/// Servicio de "A continuación": fila compacta que al tocarla se despliega en
/// la tarjeta completa (sin deslizador; el estado se cambia desde el detalle)
class HomeServicioFila extends StatefulWidget {
  const HomeServicioFila({super.key, required this.traslado, required this.numero, required this.total});

  final TrasladoEntity traslado;
  final int numero;
  final int total;

  @override
  State<HomeServicioFila> createState() => _HomeServicioFilaState();
}

class _HomeServicioFilaState extends State<HomeServicioFila> {
  bool _abierta = false;

  void _alternar() => setState(() => _abierta = !_abierta);

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: _abierta
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                HomeServicioCard(
                  traslado: widget.traslado,
                  numero: widget.numero,
                  total: widget.total,
                  deslizable: false,
                ),
                TextButton.icon(
                  onPressed: _alternar,
                  style: TextButton.styleFrom(foregroundColor: AppColors.onSurfaceMuted),
                  icon: const Icon(Icons.expand_less_rounded, size: 20),
                  label: const Text('Contraer'),
                ),
              ],
            )
          : _FilaCompacta(traslado: widget.traslado, onTap: _alternar),
    );
  }
}

/// Franja de color (ida/vuelta) + hora, etiqueta, paciente, trayecto y estado
class _FilaCompacta extends StatelessWidget {
  const _FilaCompacta({required this.traslado, required this.onTap});

  final TrasladoEntity traslado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TipoTrasladoUi? tipo = TipoTrasladoUi.de(traslado);
    final Color acento = tipo?.color ?? AppColors.primary;

    return AppTarjeta(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ColoredBox(color: acento, child: const SizedBox(width: 5)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _LineaPrincipal(traslado: traslado, tipo: tipo, acento: acento),
                    const SizedBox(height: 4),
                    _LineaSecundaria(traslado: traslado),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.expand_more_rounded, color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hora + IDA/VUELTA + paciente
class _LineaPrincipal extends StatelessWidget {
  const _LineaPrincipal({required this.traslado, required this.tipo, required this.acento});

  final TrasladoEntity traslado;
  final TipoTrasladoUi? tipo;
  final Color acento;

  @override
  Widget build(BuildContext context) {
    final TipoTrasladoUi? tipo = this.tipo;
    return Row(
      children: <Widget>[
        Text(
          ServicioRutaInfo.textoHora(traslado),
          style: AppTextStyles.title.copyWith(
            fontSize: 17,
            color: acento,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        if (tipo != null) ...<Widget>[TipoTrasladoBadge(tipo: tipo), const SizedBox(width: 8)],
        Expanded(
          child: Text(
            (traslado.pacienteNombre ?? traslado.codigo ?? 'Servicio').toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.subtitle.copyWith(fontSize: 15, color: AppColors.onSurface),
          ),
        ),
      ],
    );
  }
}

/// (Parada N ·) origen → destino + estado corto con punto de color
class _LineaSecundaria extends StatelessWidget {
  const _LineaSecundaria({required this.traslado});

  final TrasladoEntity traslado;

  static String _o(String? t) => (t != null && t.trim().isNotEmpty) ? t : 'Sin especificar';

  String _estadoCorto(EstadoTraslado e) {
    if (ServiciosFiltro.porConfirmarRecepcion(traslado)) return 'Por confirmar';
    if (e == EstadoTraslado.recibidoConductor || e == EstadoTraslado.recibido) return 'Recibido';
    return e.label;
  }

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final String parada = traslado.enRutaCompartida ? 'Parada ${traslado.rutaOrdenRecogida} · ' : '';
    final TextStyle estilo = AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted);
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            '$parada${_o(traslado.origenCompleto)} → ${_o(traslado.destinoCompleto)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: estilo.copyWith(fontWeight: FontWeight.w400),
          ),
        ),
        if (estado != null) ...<Widget>[
          const SizedBox(width: 8),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: estado.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(_estadoCorto(estado), style: estilo),
        ],
      ],
    );
  }
}
