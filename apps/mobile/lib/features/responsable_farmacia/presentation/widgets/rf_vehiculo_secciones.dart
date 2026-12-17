import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../its/presentation/cubit/its_vehiculo_cubit.dart';
import '../../../its/presentation/utils/its_formato.dart';
import '../../../its/presentation/widgets/its_form_sheet.dart';
import '../../../its/routes/its_routes.dart';
import '../utils/rf_formato.dart';
import 'rf_cambiar_botella_sheet.dart';
import 'rf_inicio_secciones.dart';

/// "Botellas de oxígeno": nivel de cada botella y botón "Cambiar botella"
class RfBotellasSeccion extends StatelessWidget {
  const RfBotellasSeccion({super.key, required this.botellas, required this.procesando});

  final List<BotellaOxigenoEntity> botellas;
  final bool procesando;

  @override
  Widget build(BuildContext context) {
    final bool varias = botellas.length > 1;
    return JefaturaBloque(
      titulo: 'Botellas de oxígeno',
      child: botellas.isEmpty
          ? const JefaturaVacio('El vehículo no tiene botellas de oxígeno registradas.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                JefaturaListaTarjeta(
                  filas: <Widget>[
                    for (final BotellaOxigenoEntity b in botellas)
                      RfFilaAviso(
                        titulo: rfNombreBotella(b, conPosicion: varias),
                        detalle: rfNivelBotella(b),
                        detalleMono: true,
                        badge: b.sinLectura
                            ? AppBadgeEstilo.neutro('Sin lectura')
                            : (b.bajo ? AppBadgeEstilo.error('Falta') : AppBadgeEstilo.ok('OK')),
                        onTap: procesando ? null : () => mostrarCambiarBotellaSheet(context, inicial: b),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                JefaturaBotonSecundario(
                  texto: 'Cambiar botella',
                  icono: Icons.swap_horiz_rounded,
                  onPressed: procesando ? null : () => mostrarCambiarBotellaSheet(context),
                ),
              ],
            ),
    );
  }
}

/// "Dotación sanitaria": primero lo que necesita atención; lo que está en regla, plegado
class RfDotacionSeccion extends StatefulWidget {
  const RfDotacionSeccion({super.key, required this.dotacion, required this.onLinea});

  final List<StockVehiculoEntity> dotacion;
  final ValueChanged<StockVehiculoEntity> onLinea;

  @override
  State<RfDotacionSeccion> createState() => _RfDotacionSeccionState();
}

class _RfDotacionSeccionState extends State<RfDotacionSeccion> {
  bool _verTodo = false;

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> equipo = widget.dotacion.where(rfEsEquipoSanitario).toList();
    // Lo que falta, antes que lo que caduca o está bajo
    final List<StockVehiculoEntity> avisos = <StockVehiculoEntity>[
      ...equipo.where(rfDotacionFalta),
      ...equipo.where((StockVehiculoEntity l) => rfDotacionConAviso(l) && !rfDotacionFalta(l)),
    ];
    final List<StockVehiculoEntity> enRegla = equipo.where((StockVehiculoEntity l) => !rfDotacionConAviso(l)).toList();
    final List<StockVehiculoEntity> visibles = <StockVehiculoEntity>[...avisos, if (_verTodo) ...enRegla];
    return JefaturaBloque(
      titulo: 'Dotación sanitaria',
      detalle: equipo.isEmpty ? null : '${equipo.length} elementos',
      child: equipo.isEmpty
          ? const JefaturaVacio('El vehículo no tiene dotación registrada.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (avisos.isEmpty && !_verTodo) const JefaturaTodoEnOrden('Toda la dotación está en regla'),
                if (visibles.isNotEmpty)
                  JefaturaListaTarjeta(
                    filas: <Widget>[
                      for (final StockVehiculoEntity l in visibles)
                        RfFilaAviso(
                          titulo: l.productoNombre ?? l.nombreComercial ?? 'Elemento',
                          detalle: _detalle(l),
                          badge: rfEstiloDotacion(l),
                          onTap: () => widget.onLinea(l),
                        ),
                    ],
                  ),
                if (enRegla.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _verTodo = !_verTodo),
                    child: Text(_verTodo ? 'Ocultar lo que está en regla' : 'Ver ${enRegla.length} en regla'),
                  ),
              ],
            ),
    );
  }

  /// "2 uds de 4 uds · Lote A-402"
  static String _detalle(StockVehiculoEntity l) {
    final int? minimo = l.cantidadMinima;
    final String cantidad = minimo == null ? rfUds(l.cantidadActual) : '${rfUds(l.cantidadActual)} de ${rfUds(minimo)}';
    final String? lote = l.lote?.trim();
    return lote == null || lote.isEmpty ? cantidad : '$cantidad · Lote $lote';
  }
}

/// "ITS (Inspección Técnico-Sanitaria)": certificado actual y "Registrar revisión ITS"
///
/// Necesita un [ItsVehiculoCubit] por encima (lo provee la página del vehículo).
class RfItsSeccion extends StatelessWidget {
  const RfItsSeccion({super.key, required this.vehiculoId});

  final String vehiculoId;

  Future<void> _abrirIts(BuildContext context) async {
    await context.push<void>('$rutaItsFarmacia/$vehiculoId');
    if (context.mounted) {
      await context.read<ItsVehiculoCubit>().cargar(vehiculoId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ItsVehiculoState state = context.watch<ItsVehiculoCubit>().state;
    final ItsEstadoVehiculoEntity? e = state.estado;
    final ItsEstado situacion = e?.estado ?? ItsEstado.sinIts;
    final DateTime? vence = e?.fechaVencimiento;
    return JefaturaBloque(
      titulo: 'ITS (Inspección Técnico-Sanitaria)',
      child: switch (state.carga) {
        CargaJefatura.cargando => const LinearProgressIndicator(),
        CargaJefatura.error => JefaturaVacio(state.error ?? 'No se ha podido cargar la ITS.'),
        CargaJefatura.listo => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            JefaturaListaTarjeta(
              filas: <Widget>[
                RfFilaAviso(
                  titulo: situacion == ItsEstado.sinIts
                      ? 'Sin ITS registrada'
                      : 'Certificado ITS ${situacion.etiqueta.toLowerCase()}',
                  detalle: vence == null ? 'Sin fecha de vencimiento' : 'Válido hasta ${rfFechaCorta.format(vence)}',
                  badge: estiloEstadoIts(situacion, dias: e?.diasRestantes),
                  onTap: () => _abrirIts(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            JefaturaBotonSecundario(
              texto: 'Registrar revisión ITS',
              icono: Icons.verified_outlined,
              onPressed: state.guardando ? null : () => mostrarItsFormSheet(context, vehiculoId: vehiculoId),
            ),
          ],
        ),
      },
    );
  }
}
