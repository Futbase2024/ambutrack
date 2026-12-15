import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_acciones.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "ITS" de la ficha completa: situación actual e inspecciones registradas.
///
/// Reutiliza el cubit y los diálogos del módulo ITS (historial y formulario).
class FichaTabIts extends StatelessWidget {
  const FichaTabIts({required this.vehiculoId, super.key});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ItsHistorialCubit>(
      key: ValueKey<String>(vehiculoId),
      create: (BuildContext _) => getIt<ItsHistorialCubit>(param1: vehiculoId)..cargar(),
      child: const _FichaItsCuerpo(),
    );
  }
}

class _FichaItsCuerpo extends StatelessWidget {
  const _FichaItsCuerpo();

  Future<void> _historial(BuildContext context, ItsEstadoVehiculoEntity e) async {
    final ItsHistorialCubit cubit = context.read<ItsHistorialCubit>();
    if (await ItsAcciones.historial(context, ItsVehiculoRef.desde(e))) {
      unawaited(cubit.cargar());
    }
  }

  Future<void> _registrar(BuildContext context, ItsEstadoVehiculoEntity e) async {
    final ItsHistorialCubit cubit = context.read<ItsHistorialCubit>();
    if (await ItsAcciones.formulario(context, ItsVehiculoRef.desde(e))) {
      unawaited(cubit.cargar());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItsHistorialCubit, ItsHistorialState>(
      builder: (BuildContext context, ItsHistorialState state) {
        final ItsEstadoVehiculoEntity? e = state.estado;
        if (state.error != null) {
          return FichaSeccion(title: 'ITS', children: <Widget>[FichaVacio(state.error!)]);
        }
        if (e == null) {
          return FichaSeccion(
            title: 'ITS',
            children: <Widget>[
              if (state.cargando) const FichaCargando() else const FichaVacio('No hay datos de ITS de este vehículo'),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _ItsSituacion(
              estado: e,
              onHistorial: () => _historial(context, e),
              onRegistrar: ItsPresentacion.puedeEscribir() ? () => _registrar(context, e) : null,
            ),
            const SizedBox(height: 24),
            _ItsInspecciones(items: state.items),
          ],
        );
      },
    );
  }
}

/// Situación actual de la ITS (mismos campos que la ficha lateral)
class _ItsSituacion extends StatelessWidget {
  const _ItsSituacion({required this.estado, required this.onHistorial, this.onRegistrar});

  final ItsEstadoVehiculoEntity estado;
  final VoidCallback onHistorial;

  /// null si el usuario no puede registrar ITS
  final VoidCallback? onRegistrar;

  @override
  Widget build(BuildContext context) {
    final ItsEstadoVehiculoEntity e = estado;
    return FichaSeccion(
      title: 'Inspección Técnico-Sanitaria',
      subtitle: 'Situación según la última inspección registrada',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FlotaPanelButton(icon: Icons.history, label: 'Historial', onPressed: onHistorial),
          if (onRegistrar != null) ...<Widget>[
            const SizedBox(width: 8),
            FlotaPanelButton(icon: Icons.add, label: 'Registrar ITS', onPressed: onRegistrar),
          ],
        ],
      ),
      children: <Widget>[
        FichaDato(
          label: 'Estado',
          child: ItsEstadoBadge(estado: e.estado),
        ),
        FichaDato(label: 'Asignable', value: e.estado.bloqueaAsignacion ? 'No (ITS bloqueante)' : 'Sí'),
        FichaDato(label: 'Vencimiento', value: fichaFecha(e.fechaVencimiento)),
        FichaDato(label: 'Días', value: ItsPresentacion.dias(e.diasRestantes)),
        FichaDato(label: 'Intervalo', value: '${e.itsIntervaloMeses} meses'),
        FichaDato(label: 'Última inspección', value: fichaFecha(e.fechaInspeccion)),
        FichaDato(label: 'Entidad certificadora', value: e.entidadCertificadora),
        FichaDato(label: 'Nº certificado', value: e.numeroCertificado, mono: true),
        FichaDato(label: 'Deficiencias pendientes', value: '${e.deficienciasPendientes}'),
        FichaDato(label: 'Certificado', value: e.documentoPath == null ? 'No adjunto' : 'Adjunto'),
      ],
    );
  }
}

/// Inspecciones registradas (la más reciente primero)
class _ItsInspecciones extends StatelessWidget {
  const _ItsInspecciones({required this.items});

  final List<VehiculoItsEntity> items;

  @override
  Widget build(BuildContext context) {
    return FichaSeccion(
      title: 'Inspecciones registradas',
      subtitle: 'Para editar o ver el certificado, abre el historial',
      children: <Widget>[
        if (items.isEmpty)
          const FichaVacio('Este vehículo no tiene ninguna ITS registrada')
        else
          for (final VehiculoItsEntity i in items)
            FichaFila(
              leading: fichaFecha(i.fechaInspeccion),
              title: i.entidadCertificadora,
              subtitle: <String>[
                if (i.numeroCertificado != null) 'Nº ${i.numeroCertificado}',
                if (i.fechaVencimiento != null) 'Vence ${fichaFecha(i.fechaVencimiento)}',
              ].join(' · '),
              estado: FichaEstadoPill(text: i.resultado.etiqueta, color: ItsPresentacion.colorResultado(i.resultado)),
              trailing: i.deficiencias.isEmpty ? null : '${i.deficiencias.length} deficiencias',
            ),
      ],
    );
  }
}
