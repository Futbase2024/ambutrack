import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../servicios/presentation/widgets/aviso_traslado_otro_dia.dart';
import '../../../servicios/presentation/widgets/card/servicio_ruta_info.dart';
import '../../../servicios/presentation/widgets/estado_traslado_ui.dart';
import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import '../../../servicios/presentation/widgets/tipo_traslado_ui.dart';
import 'home_servicio_accion.dart';

/// Servicio de "A continuación": fila compacta con su propio deslizador.
/// Desde [_anchoEnLinea] el deslizador va a la derecha (fila de ~76 dp);
/// en móvil va debajo. Al tocar la fila se abre el detalle.
class HomeServicioCompacto extends StatelessWidget {
  const HomeServicioCompacto({super.key, required this.traslado, this.avisoAntes});

  final TrasladoEntity traslado;

  /// Texto de confirmación si avanzar este servicio se salta la ruta (o null)
  final String? Function(EstadoTraslado siguiente)? avisoAntes;

  static const double _anchoEnLinea = 600;
  static const double _anchoDeslizador = 240;

  @override
  Widget build(BuildContext context) {
    final TipoTrasladoUi? tipo = TipoTrasladoUi.de(traslado);
    final Color acento = tipo?.color ?? AppColors.primary;
    void abrir() => context.push('/servicios/${traslado.id}', extra: traslado);

    final Widget textos = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _LineaPrincipal(traslado: traslado, tipo: tipo, acento: acento),
        const SizedBox(height: 4),
        _LineaSecundaria(traslado: traslado),
        if (!ServiciosFiltro.esDeHoy(traslado)) ...<Widget>[
          const SizedBox(height: 6),
          AvisoTrasladoOtroDia(traslado: traslado),
        ],
      ],
    );
    final Widget accion =
        HomeServicioAccion(traslado: traslado, compacta: true, avisoAntes: avisoAntes, onAbrir: abrir);

    return AppTarjeta(
      padding: EdgeInsets.zero,
      onTap: abrir,
      child: Stack(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 10, 12, 10),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                if (c.maxWidth >= _anchoEnLinea) {
                  return Row(
                    children: <Widget>[
                      Expanded(child: textos),
                      const SizedBox(width: 12),
                      SizedBox(width: _anchoDeslizador, child: accion),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[textos, const SizedBox(height: 8), accion],
                );
              },
            ),
          ),
          // Franja de color ida/vuelta
          Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: acento)),
        ],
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
