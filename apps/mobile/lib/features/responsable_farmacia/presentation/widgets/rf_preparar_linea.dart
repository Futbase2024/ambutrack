import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../utils/rf_formato.dart';
import '../utils/rf_grupo_solicitud.dart';
import 'rf_hoja_stitch.dart';

/// true si [lote] caduca el mismo día (o antes) que el lote FEFO: no hace falta motivo
bool equivaleAFefo(LoteAlmacenEntity lote, List<LoteAlmacenEntity> lotes) {
  final LoteAlmacenEntity? fefo = lotes.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull;
  return fefo == null || lote.esFefo || lote.fechaCaducidad == fefo.fechaCaducidad;
}

/// Estado editable de una línea de la hoja "Preparar" (lote, unidades, motivo FEFO y retirada del caducado)
class RfControlPreparacion {
  RfControlPreparacion(this.solicitud) : cantidad = TextEditingController(text: '${solicitud.cantidad}');

  final SolicitudReposicionEntity solicitud;
  final TextEditingController cantidad;
  final TextEditingController motivo = TextEditingController();

  /// null mientras se cargan
  List<LoteAlmacenEntity>? lotes;
  LoteAlmacenEntity? elegido;
  bool retirarCaducado = true;

  void asignarLotes(List<LoteAlmacenEntity> todos) {
    lotes = todos.where((LoteAlmacenEntity l) => !l.caducado).toList();
    elegido = lotes!.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull ?? lotes!.firstOrNull;
  }

  bool get fefo => elegido == null || equivaleAFefo(elegido!, lotes ?? const <LoteAlmacenEntity>[]);

  /// El vehículo tiene caducado el lote por el que se pidió
  bool get hayCaducado {
    final DateTime? f = solicitud.loteFechaCaducidad;
    return solicitud.loteVehiculoId != null && f != null && f.isBefore(DateUtils.dateOnly(DateTime.now()));
  }

  int get unidades => int.tryParse(cantidad.text) ?? 0;

  bool get valida {
    final LoteAlmacenEntity? l = elegido;
    return l != null && unidades > 0 && unidades <= l.disponible && (fefo || motivo.text.trim().isNotEmpty);
  }

  RfPreparacionLinea get linea => RfPreparacionLinea(
    solicitud: solicitud,
    lote: elegido!,
    cantidad: unidades,
    motivoNoFefo: fefo ? null : motivo.text.trim(),
    retirarCaducado: hayCaducado && retirarCaducado,
  );

  void dispose() {
    cantidad.dispose();
    motivo.dispose();
  }
}

/// "SF-2026-08 (Cad. 09/2027 · 64 uds)"
String rfTextoLote(LoteAlmacenEntity l) {
  final String cad = l.fechaCaducidad == null ? 'Sin caducidad' : 'Cad. ${rfMesAnio.format(l.fechaCaducidad!)}';
  return '${l.lote ?? 'Sin lote'} ($cad · ${rfUds(l.disponible)})';
}

/// Una línea de la hoja "Preparar": producto pedido, lote asignado y cantidad a entregar
class RfPrepararLinea extends StatelessWidget {
  const RfPrepararLinea({super.key, required this.control, required this.enabled, required this.onChanged});

  final RfControlPreparacion control;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = control.solicitud;
    final List<LoteAlmacenEntity>? lotes = control.lotes;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(s.productoNombre ?? 'Material', style: JefaturaTexto.labelLg)),
              Text('Pide ${rfUds(s.cantidad)}', style: JefaturaTexto.labelSm),
            ],
          ),
          const SizedBox(height: 8),
          if (lotes == null)
            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator())
          else if (lotes.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'No hay stock vigente de este material en el almacén.',
                style: JefaturaTexto.labelMd.copyWith(color: AppColors.error),
              ),
            )
          else ...<Widget>[
            RfCampoEtiquetado(
              etiqueta: 'Lote asignado',
              child: _SelectorLote(control: control, enabled: enabled, onChanged: onChanged),
            ),
            RfCampoEtiquetado(
              etiqueta: 'Cantidad a entregar (uds)',
              child: TextField(
                controller: control.cantidad,
                enabled: enabled,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                style: JefaturaTexto.labelLg.copyWith(fontWeight: FontWeight.w400),
                onChanged: (_) => onChanged(),
                decoration: rfDecoracionCampo(
                  error: control.elegido != null && control.unidades > control.elegido!.disponible
                      ? 'Máximo ${control.elegido!.disponible}'
                      : null,
                ),
              ),
            ),
            if (!control.fefo) _MotivoFefo(control: control, enabled: enabled, onChanged: onChanged),
            if (control.hayCaducado) _RetirarCaducado(control: control, enabled: enabled, onChanged: onChanged),
          ],
        ],
      ),
    );
  }
}

class _SelectorLote extends StatelessWidget {
  const _SelectorLote({required this.control, required this.enabled, required this.onChanged});

  final RfControlPreparacion control;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final List<LoteAlmacenEntity> lotes = control.lotes ?? const <LoteAlmacenEntity>[];
    return DropdownButtonFormField<String>(
      initialValue: control.elegido?.stockId,
      isExpanded: true,
      decoration: rfDecoracionCampo(),
      style: JefaturaTexto.monoMd,
      items: <DropdownMenuItem<String>>[
        for (final LoteAlmacenEntity l in lotes)
          DropdownMenuItem<String>(value: l.stockId, child: Text(rfTextoLote(l), overflow: TextOverflow.ellipsis)),
      ],
      onChanged: enabled
          ? (String? id) {
              control.elegido = lotes.firstWhere((LoteAlmacenEntity l) => l.stockId == id);
              onChanged();
            }
          : null,
    );
  }
}

class _MotivoFefo extends StatelessWidget {
  const _MotivoFefo({required this.control, required this.enabled, required this.onChanged});

  final RfControlPreparacion control;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return RfCampoEtiquetado(
      etiqueta: 'Hay otro lote que caduca antes: indica el motivo',
      child: TextField(
        controller: control.motivo,
        enabled: enabled,
        textInputAction: TextInputAction.next,
        onChanged: (_) => onChanged(),
        decoration: rfDecoracionCampo(hint: 'Motivo para no usar el lote que antes caduca'),
      ),
    );
  }
}

class _RetirarCaducado extends StatelessWidget {
  const _RetirarCaducado({required this.control, required this.enabled, required this.onChanged});

  final RfControlPreparacion control;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = control.solicitud;
    return CheckboxListTile(
      value: control.retirarCaducado,
      contentPadding: EdgeInsets.zero,
      dense: true,
      activeColor: AppColors.primary,
      onChanged: enabled
          ? (bool? v) {
              control.retirarCaducado = v ?? true;
              onChanged();
            }
          : null,
      title: Text(
        'Retirar el lote caducado ${s.loteVehiculo ?? ''} (${rfFechaCorta.format(s.loteFechaCaducidad!)})',
        style: JefaturaTexto.labelMd,
      ),
      subtitle: const Text('Se da de baja como caducado al entregar', style: JefaturaTexto.labelSm),
    );
  }
}
