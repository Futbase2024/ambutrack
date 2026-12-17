import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/ruta_compartida_conductor.dart';
import '../../bloc/traslados_bloc.dart';
import '../../bloc/traslados_state.dart';
import '../detalle/detalle_acciones_externas.dart';
import '../detalle/detalle_ruta_punto.dart';

/// Tarjeta "Siguiente parada" de la ruta compartida (varios pacientes a la vez):
/// qué toca ahora (recoger o dejar), a quién, dónde y a qué hora, con acceso
/// directo al navegador. Se actualiza en tiempo real con cada cambio de estado.
class SiguienteParadaCard extends StatelessWidget {
  const SiguienteParadaCard({super.key, required this.traslados});

  /// Traslados de la ruta (se usa la versión más reciente del stream si la hay)
  final List<TrasladoEntity> traslados;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrasladosBloc, TrasladosState>(
      builder: (BuildContext context, TrasladosState s) => _Tarjeta(
        ruta: RutaCompartidaConductor.de(<TrasladoEntity>[
          for (final TrasladoEntity t in traslados)
            (s is TrasladosLoaded ? s.getTrasladoById(t.id) : null) ?? t,
        ]),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.ruta});

  final RutaCompartidaConductor ruta;

  static final DateFormat _hhmm = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final ParadaRutaConductor? p = ruta.siguiente;
    if (p == null) return const SizedBox.shrink();
    final TrasladoEntity t = p.traslado;
    final Color color = p.esRecogida ? AppColors.primary : AppColors.secondary;
    final PuntoRuta punto = PuntoRuta.desde(
      etiqueta: p.esRecogida ? 'Recoger' : 'Dejar',
      color: color,
      tipo: p.esRecogida ? t.tipoOrigen : t.tipoDestino,
      valor: p.esRecogida ? t.origen : t.destino,
      paciente: t.paciente,
    );
    final DateTime? hora = p.hora;
    final String? navegarA = punto.navegarA;
    return AppTarjeta(
      radio: 16,
      padding: const EdgeInsets.all(16),
      colorBorde: color.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Cabecera(numero: ruta.numeroDe(p), total: ruta.paradas.length),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Icon(p.esRecogida ? Icons.person_add_alt_1_outlined : Icons.flag_outlined, size: 22, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${punto.etiqueta} · ${(t.pacienteNombre ?? 'Paciente').toUpperCase()}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.subtitle.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            punto.nombre ?? 'Sin dirección',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
          ),
          if (hora != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              p.esRecogida ? 'Recogida estimada ${_hhmm.format(hora)}' : 'Cita ${_hhmm.format(hora)}',
              style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted),
            ),
          ],
          if (navegarA != null) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => DetalleAccionesExternas.navegar(context, navegarA),
                icon: const Icon(Icons.navigation_outlined),
                label: const Text('Navegar'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Siguiente parada · 2 de 6" con el icono de ruta compartida
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.numero, required this.total});

  final int numero;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.alt_route, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Siguiente parada',
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
        ),
        Text('$numero de $total', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}
