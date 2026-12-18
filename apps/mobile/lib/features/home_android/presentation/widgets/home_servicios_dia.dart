import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import '../../domain/siguiente_accion.dart';
import 'home_confirmar_recepciones.dart';
import 'home_servicio_card.dart';
import 'home_servicios_resumen.dart';
import 'home_servicios_siguientes.dart';

/// Servicios de inicio: resumen, la siguiente acción sugerida en grande y el
/// resto en tarjetas compactas, todas con deslizador. Con 840 px o más, dos
/// columnas. Se recalcula en cada cambio de estado y cada minuto (Inicio repinta).
class HomeServiciosDia extends StatelessWidget {
  const HomeServiciosDia({super.key, required this.traslados, required this.onConfirmarRecepciones});

  /// Servicios pendientes en orden de hora
  final List<TrasladoEntity> traslados;

  /// Confirma de una vez los servicios de hoy pendientes de recepción
  final void Function(List<TrasladoEntity> porConfirmar) onConfirmarRecepciones;

  static const double _anchoDosColumnas = 840;

  @override
  Widget build(BuildContext context) {
    final SugerenciaAccion? sugerencia = SiguienteAccion.de(traslados);
    final List<TrasladoEntity> orden = SiguienteAccion.ordenar(traslados, sugerencia);
    final int total = orden.length;
    final List<TrasladoEntity> porConfirmar = orden
        .where((TrasladoEntity t) => ServiciosFiltro.porConfirmarRecepcion(t) && ServiciosFiltro.esDeHoy(t))
        .toList();

    // Al cambiar la acción sugerida, la nueva tarjeta entra con un fundido
    final Widget actual = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (Widget child, Animation<double> a) => FadeTransition(
        opacity: a,
        child: SizeTransition(sizeFactor: a, alignment: Alignment.topCenter, child: child),
      ),
      child: HomeServicioCard(
        key: ValueKey<String>(orden.first.id),
        traslado: orden.first,
        numero: 1,
        total: total,
        sugerencia: sugerencia,
      ),
    );
    final Widget siguientes = HomeServiciosSiguientes(traslados: orden.skip(1).toList(), sugerencia: sugerencia);
    final Widget? confirmar = porConfirmar.length >= 2
        ? HomeConfirmarRecepciones(
            cantidad: porConfirmar.length,
            onConfirmar: () => onConfirmarRecepciones(porConfirmar),
          )
        : null;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final bool ancha = c.maxWidth >= _anchoDosColumnas && total > 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (total > 1) ...<Widget>[HomeServiciosResumen(traslados: orden), const SizedBox(height: 12)],
            if (confirmar != null) ...<Widget>[confirmar, const SizedBox(height: 12)],
            if (ancha)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(flex: 5, child: actual),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: siguientes),
                ],
              )
            else ...<Widget>[
              actual,
              if (total > 1) ...<Widget>[const SizedBox(height: 16), siguientes],
            ],
          ],
        );
      },
    );
  }
}
