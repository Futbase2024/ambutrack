import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import 'home_confirmar_recepciones.dart';
import 'home_servicio_card.dart';
import 'home_servicios_resumen.dart';
import 'home_servicios_siguientes.dart';

/// Servicios de inicio: resumen, el servicio actual en grande (con deslizador)
/// y el resto en filas compactas. Con 840 px o más, dos columnas.
class HomeServiciosDia extends StatelessWidget {
  const HomeServiciosDia({super.key, required this.traslados, required this.onConfirmarRecepciones});

  /// Servicios pendientes en orden (el primero es el actual)
  final List<TrasladoEntity> traslados;

  /// Confirma de una vez los servicios de hoy pendientes de recepción
  final void Function(List<TrasladoEntity> porConfirmar) onConfirmarRecepciones;

  static const double _anchoDosColumnas = 840;

  @override
  Widget build(BuildContext context) {
    final int total = traslados.length;
    final List<TrasladoEntity> porConfirmar = traslados
        .where((TrasladoEntity t) => ServiciosFiltro.porConfirmarRecepcion(t) && ServiciosFiltro.esDeHoy(t))
        .toList();

    final Widget actual = HomeServicioCard(
      key: ValueKey<String>(traslados.first.id),
      traslado: traslados.first,
      numero: 1,
      total: total,
    );
    final Widget siguientes = HomeServiciosSiguientes(traslados: traslados.skip(1).toList(), total: total);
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
            if (total > 1) ...<Widget>[HomeServiciosResumen(traslados: traslados), const SizedBox(height: 12)],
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
