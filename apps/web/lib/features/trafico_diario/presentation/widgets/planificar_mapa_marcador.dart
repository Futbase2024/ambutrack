import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:flutter/material.dart';

/// Marcador que se pulsa para ver la ficha y se arrastra (pulsación larga) al panel de conductores.
///
/// En modo ruta, [numeroRuta] muestra la posición en la que se eligió el traslado.
class MarcadorInteractivoMapa extends StatelessWidget {
  const MarcadorInteractivoMapa({
    required this.traslado,
    required this.color,
    required this.seleccionado,
    required this.onTap,
    this.numeroRuta,
    super.key,
  });

  final TrasladoEntity traslado;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;
  final int? numeroRuta;

  @override
  Widget build(BuildContext context) {
    final int? n = numeroRuta;
    final Widget marcador = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned.fill(
              child: MarcadorTrasladoMapa(traslado: traslado, color: color, seleccionado: seleccionado || n != null),
            ),
            if (n != null) Positioned(top: -9, right: -9, child: _NumeroRuta(numero: n)),
          ],
        ),
      ),
    );
    final GrupoPlanificacion g = GrupoPlanificacion.of(traslado);
    if (g != GrupoPlanificacion.sinAsignar && g != GrupoPlanificacion.asignados) {
      return marcador;
    }
    return LongPressDraggable<TrasladosArrastrados>(
      data: TrasladosArrastrados(<String>[traslado.id]),
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 52,
          height: 26,
          child: MarcadorTrasladoMapa(traslado: traslado, color: color, seleccionado: true),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: marcador),
      child: marcador,
    );
  }
}

class _NumeroRuta extends StatelessWidget {
  const _NumeroRuta({required this.numero});

  final int numero;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        '$numero',
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// Aviso en el centro del mapa cuando no hay traslados que mostrar
class MapaSinTraslados extends StatelessWidget {
  const MapaSinTraslados({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No hay traslados este día', style: TextStyle(color: AppColors.gray600)),
        ),
      ),
    );
  }
}
