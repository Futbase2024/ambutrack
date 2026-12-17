import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Datos generales: tipo, marca y modelo, kilometraje, próxima revisión y base
class JmVehiculoDatos extends StatelessWidget {
  const JmVehiculoDatos({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final double? km = vehiculo.kmActual;
    final int? kmProximo = vehiculo.kmProximoMantenimiento;
    final NumberFormat n = NumberFormat.decimalPattern('es');
    final String modelo = '${vehiculo.marca} ${vehiculo.modelo}'.trim();
    final String? base = vehiculo.ubicacionActual?.trim();
    return AppTarjeta(
      child: Column(
        children: <Widget>[
          JefaturaFilaDato(etiqueta: 'Tipo', valor: vehiculo.tipoVehiculo),
          if (modelo.isNotEmpty) JefaturaFilaDato(etiqueta: 'Marca y modelo', valor: modelo),
          if (km != null)
            JefaturaFilaDato(
              etiqueta: 'Kilometraje actual',
              valor: '${n.format(km.round())} km',
              estiloValor: JefaturaTexto.monoMd.copyWith(color: AppColors.primary),
            ),
          if (kmProximo != null)
            JefaturaFilaDato(
              etiqueta: 'Próxima revisión',
              valor: '${n.format(kmProximo)} km',
              estiloValor: JefaturaTexto.monoMd,
            ),
          if (base != null && base.isNotEmpty) JefaturaFilaDato(etiqueta: 'Base asignada', valor: base),
        ],
      ),
    );
  }
}

/// ITV, seguro, homologación y documentos de la dotación con su estado
class JmDocumentacionSeccion extends StatelessWidget {
  const JmDocumentacionSeccion({super.key, required this.vehiculo, required this.dotacion});

  final VehiculoEntity vehiculo;
  final List<StockVehiculoEntity> dotacion;

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> documentos = dotacion
        .where((StockVehiculoEntity l) => l.esDocumento && !l.excluido && l.fechaCaducidad != null)
        .toList();
    return JefaturaBloque(
      titulo: 'ITV y documentación',
      child: JefaturaListaTarjeta(
        filas: <Widget>[
          _FilaVencimiento(nombre: 'ITV periódica', fecha: vehiculo.proximaItv),
          _FilaVencimiento(nombre: 'Seguro obligatorio', fecha: vehiculo.fechaVencimientoSeguro, renovacion: true),
          _FilaVencimiento(nombre: 'Homologación sanitaria', fecha: vehiculo.fechaVencimientoHomologacion),
          _FilaVencimiento(nombre: 'Caducidad del vehículo', fecha: vehiculo.fechaCaducidad),
          for (final StockVehiculoEntity d in documentos)
            _FilaVencimiento(nombre: d.productoNombre ?? 'Documento', fecha: d.fechaCaducidad),
        ],
      ),
    );
  }
}

class _FilaVencimiento extends StatelessWidget {
  const _FilaVencimiento({required this.nombre, required this.fecha, this.renovacion = false});

  final String nombre;
  final DateTime? fecha;

  /// "Renovación dd/mm/aaaa" en lugar de "Válida hasta…"
  final bool renovacion;

  @override
  Widget build(BuildContext context) {
    final DateTime? f = fecha?.toLocal();
    final String detalle = f == null
        ? 'Sin fecha registrada'
        : '${renovacion ? 'Renovación' : 'Válida hasta'} ${_fecha.format(f)}';
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(nombre, style: JefaturaTexto.labelLg),
                Text(detalle, style: JefaturaTexto.labelSm),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (f != null) AppBadgeEstado(estilo: estiloVencimiento(f)),
        ],
      ),
    );
  }
}

/// Equipos de la dotación (categorías "Equipos de…") con su cantidad
class JmEquipamientoSeccion extends StatelessWidget {
  const JmEquipamientoSeccion({super.key, required this.dotacion});

  final List<StockVehiculoEntity> dotacion;

  static const int _maximo = 8;

  static bool _esEquipo(StockVehiculoEntity l) =>
      !l.esDocumento && !l.excluido && (l.categoriaNombre?.toLowerCase().startsWith('equipos') ?? false);

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> equipos = dotacion.where(_esEquipo).toList()
      ..sort(
        (StockVehiculoEntity a, StockVehiculoEntity b) => (a.productoNombre ?? '').compareTo(b.productoNombre ?? ''),
      );
    final int resto = equipos.length - _maximo;
    return JefaturaBloque(
      titulo: 'Equipamiento asignado',
      child: equipos.isEmpty
          ? const JefaturaTodoEnOrden('Sin equipos registrados en la dotación.')
          : JefaturaListaTarjeta(
              filas: <Widget>[
                for (final StockVehiculoEntity e in equipos.take(_maximo)) _FilaEquipo(equipo: e),
                if (resto > 0)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('y $resto equipos más', style: JefaturaTexto.labelSm),
                  ),
              ],
            ),
    );
  }
}

class _FilaEquipo extends StatelessWidget {
  const _FilaEquipo({required this.equipo});

  final StockVehiculoEntity equipo;

  @override
  Widget build(BuildContext context) {
    final bool falta = equipo.cantidadActual < (equipo.cantidadMinima ?? 1);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              (equipo.productoNombre ?? 'Equipo').toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: JefaturaTexto.labelMd,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '× ${equipo.cantidadActual}',
            style: JefaturaTexto.monoMd.copyWith(color: falta ? AppColors.emergency : AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

/// Fecha y responsable del último checklist ("Hoy 06:50 · JAVIER RUIZ")
String? detalleUltimoChecklist(ChecklistVehiculoEntity? c) =>
    c == null ? null : '${fechaCorta(c.fechaRealizacion)} · ${c.realizadoPorNombre.toUpperCase()}';
