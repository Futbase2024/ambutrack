import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/storage_documento.dart';
import 'package:ambutrack_web/features/itv_revisiones/presentation/bloc/itv_revision_bloc.dart';
import 'package:ambutrack_web/features/itv_revisiones/presentation/bloc/itv_revision_state.dart';
import 'package:ambutrack_web/features/itv_revisiones/presentation/widgets/gestion/itv_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/bloc/documentacion_vehiculos_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/bloc/documentacion_vehiculos_state.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/widgets/gestion/documentacion_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pestaña "Documentación": seguros, permisos y demás documentos + ITV y revisiones
class FichaTabDocumentacion extends StatelessWidget {
  const FichaTabDocumentacion({required this.vehiculoId, this.fichaTecnica, super.key});

  final String vehiculoId;

  /// Datos de la tarjeta ITV (para enlazar su documento)
  final FichaTecnicaVehiculo? fichaTecnica;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Documentos(vehiculoId: vehiculoId),
        const SizedBox(height: 24),
        _FichaTecnica(ficha: fichaTecnica),
        const SizedBox(height: 24),
        _Itv(vehiculoId: vehiculoId),
      ],
    );
  }
}

class _Documentos extends StatelessWidget {
  const _Documentos({required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DocumentacionVehiculosBloc, DocumentacionVehiculosState>(
      builder: (BuildContext context, DocumentacionVehiculosState state) {
        final List<DocumentacionVehiculoEntity> docs = state is DocumentacionVehiculosLoaded
            ? (state.documentos.where((DocumentacionVehiculoEntity d) => d.vehiculoId == vehiculoId).toList()
              ..sort((DocumentacionVehiculoEntity a, DocumentacionVehiculoEntity b) =>
                  a.fechaVencimiento.compareTo(b.fechaVencimiento)))
            : <DocumentacionVehiculoEntity>[];
        int count(Set<String> estados) => docs.where((DocumentacionVehiculoEntity d) => estados.contains(d.estado)).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FichaKpiRow(
              kpis: <FichaKpi>[
                FichaKpi(label: 'Documentos', value: '${docs.length}'),
                FichaKpi(label: 'Vigentes', value: '${count(<String>{'vigente'})}', color: AppColors.success),
                FichaKpi(
                  label: 'Próx. a vencer',
                  value: '${count(<String>{'proxima_vencer'})}',
                  color: AppColors.warning,
                ),
                FichaKpi(label: 'Vencidos', value: '${count(<String>{'vencida', 'vencido'})}', color: AppColors.error),
              ],
            ),
            FichaSeccion(
              title: 'Documentos del vehículo',
              subtitle: 'Ordenados por fecha de vencimiento',
              children: <Widget>[
                if (state is DocumentacionVehiculosError)
                  FichaVacio(state.message)
                else if (state is! DocumentacionVehiculosLoaded)
                  const FichaCargando()
                else if (docs.isEmpty)
                  const FichaVacio('Este vehículo no tiene documentación registrada')
                else
                  for (final DocumentacionVehiculoEntity d in docs)
                    FichaFila(
                      leading: fichaFecha(d.fechaVencimiento),
                      title: docTipoLabel(d),
                      subtitle: <String>[d.numeroPoliza, d.compania].where((String s) => s.trim().isNotEmpty).join(' · '),
                      estado: FichaEstadoPill(text: docEstadoLabel(d.estado), color: docEstadoColor(d.estado)),
                    ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Itv extends StatelessWidget {
  const _Itv({required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItvRevisionBloc, ItvRevisionState>(
      builder: (BuildContext context, ItvRevisionState state) {
        final List<ItvRevisionEntity> items = state is ItvRevisionLoaded
            ? (state.itvRevisiones.where((ItvRevisionEntity i) => i.vehiculoId == vehiculoId).toList()
              ..sort((ItvRevisionEntity a, ItvRevisionEntity b) => b.fecha.compareTo(a.fecha)))
            : <ItvRevisionEntity>[];
        return FichaSeccion(
          title: 'ITV y revisiones',
          children: <Widget>[
            if (state is ItvRevisionError)
              FichaVacio(state.message)
            else if (state is! ItvRevisionLoaded)
              const FichaCargando()
            else if (items.isEmpty)
              const FichaVacio('Este vehículo no tiene ITV ni revisiones registradas')
            else
              for (final ItvRevisionEntity i in items)
                FichaFila(
                  leading: fichaFecha(i.fecha),
                  title: i.tipo.displayName,
                  subtitle: i.fechaVencimiento == null ? null : 'Vence ${fichaFecha(i.fechaVencimiento)}',
                  estado: FichaEstadoPill(text: i.resultado.displayName, color: itvResultadoColor(i.resultado)),
                  trailing: i.estado.displayName,
                ),
          ],
        );
      },
    );
  }
}

/// Tarjeta ITV (ficha técnica) adjunta al vehículo
class _FichaTecnica extends StatelessWidget {
  const _FichaTecnica({required this.ficha});

  final FichaTecnicaVehiculo? ficha;

  @override
  Widget build(BuildContext context) {
    final String? url = ficha?.fichaTecnicaUrl;
    final String? tarjeta = ficha?.tarjetaItv;
    return FichaSeccion(
      title: 'Ficha técnica (tarjeta ITV)',
      trailing: url == null
          ? null
          : TextButton.icon(
              onPressed: () => unawaited(StorageDocumento.abrir(url)),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18, color: AppColors.info),
              label: const Text('Ver ficha técnica'),
            ),
      children: <Widget>[
        if (url == null)
          const FichaVacio('Sin ficha técnica: súbela desde "Editar vehículo" → "Leer ficha técnica"')
        else
          FichaFila(
            leading: 'Tarjeta ITV',
            title: 'Ficha técnica',
            subtitle: tarjeta == null ? null : 'Nº de serie $tarjeta',
            estado: const FichaEstadoPill(text: 'Adjunta', color: AppColors.success),
            onTap: () => unawaited(StorageDocumento.abrir(url)),
          ),
      ],
    );
  }
}
