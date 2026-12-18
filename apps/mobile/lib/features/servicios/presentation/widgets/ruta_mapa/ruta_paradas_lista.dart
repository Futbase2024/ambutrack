import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../domain/ruta_compartida_conductor.dart';
import '../../../domain/ruta_mapa_puntos.dart';
import '../detalle/detalle_acciones_externas.dart';
import 'ruta_mapa_vista.dart';

/// Paradas de la ruta en orden: recoger/dejar, paciente, dirección, hora y
/// pacientes a bordo. Tocar una abre el servicio; la flecha abre el navegador.
class RutaParadasLista extends StatelessWidget {
  const RutaParadasLista({super.key, required this.ruta, required this.puntos});

  final RutaCompartidaConductor ruta;
  final Map<String, LatLng> puntos;

  @override
  Widget build(BuildContext context) {
    final ParadaRutaConductor? siguiente = ruta.siguiente;
    final int quedan = ruta.paradas.where(RutaCompartidaConductor.pendiente).length;
    int aBordo = 0;
    final List<int> ocupacion = <int>[
      for (final ParadaRutaConductor p in ruta.paradas) aBordo += p.esRecogida ? 1 : -1,
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: ruta.paradas.length + 1,
      separatorBuilder: (_, int i) => i == 0 ? const SizedBox(height: 8) : const Divider(height: 1),
      itemBuilder: (BuildContext context, int i) {
        if (i == 0) {
          return Text(
            '${ruta.paradas.length} paradas · quedan $quedan',
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.onSurfaceMuted),
          );
        }
        final ParadaRutaConductor p = ruta.paradas[i - 1];
        final LatLng? ll = puntos[RutaMapaPuntos.clave(p)];
        return _ParadaFila(
          parada: p,
          aBordo: ocupacion[i - 1],
          esSiguiente: identical(p, siguiente),
          navegarA: ll != null ? '${ll.latitude},${ll.longitude}' : _direccion(p),
        );
      },
    );
  }

  static String? _direccion(ParadaRutaConductor p) {
    final String? d = p.esRecogida ? p.traslado.origenCompleto : p.traslado.destinoCompleto;
    return (d != null && d.trim().isNotEmpty) ? d : null;
  }
}

class _ParadaFila extends StatelessWidget {
  const _ParadaFila({required this.parada, required this.aBordo, required this.esSiguiente, this.navegarA});

  final ParadaRutaConductor parada;
  final int aBordo;
  final bool esSiguiente;
  final String? navegarA;

  static final DateFormat _hhmm = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final ParadaRutaConductor p = parada;
    final TrasladoEntity t = p.traslado;
    final bool hecha = !RutaCompartidaConductor.pendiente(p);
    final Color color = RutaMapaVista.colorDe(p);
    final DateTime? hora = p.hora;
    final String? destinoNav = hecha ? null : navegarA;
    return InkWell(
      onTap: () => context.push('/servicios/${t.id}', extra: t),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            RutaMarcadorNumero(numero: p.orden, color: color, tamano: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${p.esRecogida ? 'Recoger' : 'Dejar'} · ${(t.pacienteNombre ?? 'Paciente').toUpperCase()}',
                    style: AppTextStyles.subtitle.copyWith(
                      color: color,
                      decoration: hecha ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (p.esRecogida ? t.origenCompleto : t.destinoCompleto) ?? 'Sin dirección',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    <String>[
                      if (hecha) 'Hecha',
                      if (esSiguiente) 'Siguiente',
                      if (hora != null) '${p.esRecogida ? 'Recogida estimada' : 'Cita'} ${_hhmm.format(hora)}',
                      '$aBordo a bordo',
                    ].join(' · '),
                    style: AppTextStyles.caption.copyWith(
                      color: esSiguiente ? color : AppColors.onSurfaceMuted,
                      fontWeight: esSiguiente ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
            if (destinoNav != null)
              IconButton(
                tooltip: 'Navegar',
                onPressed: () => DetalleAccionesExternas.navegar(context, destinoNav),
                icon: Icon(Icons.navigation_outlined, color: color),
              ),
          ],
        ),
      ),
    );
  }
}
