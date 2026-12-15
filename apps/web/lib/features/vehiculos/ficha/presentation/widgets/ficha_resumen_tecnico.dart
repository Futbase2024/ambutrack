import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/bloc/documentacion_vehiculos_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/bloc/documentacion_vehiculos_state.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/widgets/gestion/documentacion_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_columns.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Columna fija con los datos técnicos y vencimientos clave del vehículo
class FichaResumenTecnico extends StatelessWidget {
  const FichaResumenTecnico({required this.vehiculo, super.key});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final VehiculoEntity v = vehiculo;
    final String? proxRevision = v.kmProximoMantenimiento != null
        ? flotaKm(v.kmProximoMantenimiento)
        : (v.proximoMantenimiento == null ? null : fichaFecha(v.proximoMantenimiento));
    return FichaSeccion(
      title: 'Resumen técnico',
      children: <Widget>[
        FichaDato(label: 'Bastidor', value: v.numeroBastidor, mono: true),
        FichaDato(label: 'Año fabricación', value: '${v.anioFabricacion}'),
        FichaDato(label: 'Adquisición', value: v.fechaAdquisicion == null ? null : fichaFecha(v.fechaAdquisicion)),
        if (v.fechaCaducidad == null)
          const FichaDato(label: 'Caducidad')
        else
          FichaDato(label: 'Caducidad', child: _FechaVence(fecha: v.fechaCaducidad!)),
        FichaDato(label: 'Km actuales', value: v.kmActual == null ? null : flotaKm(v.kmActual)),
        FichaDato(label: 'Próx. ITV', child: _FechaVence(fecha: v.proximaItv)),
        _PolizaSeguro(vehiculo: v),
        FichaDato(label: 'Próx. revisión', value: proxRevision),
        FichaDato(label: 'Cert. técnico-sanit.', child: _CertificadoSanitario(vehiculo: v)),
      ],
    );
  }
}

/// Número de póliza del seguro vigente (de la documentación del vehículo)
class _PolizaSeguro extends StatelessWidget {
  const _PolizaSeguro({required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DocumentacionVehiculosBloc, DocumentacionVehiculosState>(
      builder: (BuildContext context, DocumentacionVehiculosState state) {
        final List<DocumentacionVehiculoEntity> seguros = state is DocumentacionVehiculosLoaded
            ? (state.documentos
                .where((DocumentacionVehiculoEntity d) =>
                    d.vehiculoId == vehiculo.id && docTipoLabel(d).toLowerCase().contains('seguro'))
                .toList()
              ..sort((DocumentacionVehiculoEntity a, DocumentacionVehiculoEntity b) =>
                  b.fechaVencimiento.compareTo(a.fechaVencimiento)))
            : <DocumentacionVehiculoEntity>[];
        final DocumentacionVehiculoEntity? seguro = seguros.firstOrNull;
        if (seguro == null) {
          return FichaDato(label: 'Seguro (vence)', child: _FechaVence(fecha: vehiculo.fechaVencimientoSeguro));
        }
        return FichaDato(label: 'Póliza seguro', value: seguro.numeroPoliza, mono: true);
      },
    );
  }
}

/// Fecha coloreada según la cercanía del vencimiento
class _FechaVence extends StatelessWidget {
  const _FechaVence({required this.fecha});

  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    final Color? color = vehiculoVencimientoColor(fecha);
    return Text(
      fichaFecha(fecha),
      style: AppTypography.bodyMedium.copyWith(color: color ?? AppColors.onSurface),
    );
  }
}

/// Vigencia de la homologación técnico-sanitaria
class _CertificadoSanitario extends StatelessWidget {
  const _CertificadoSanitario({required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final Color? color = vehiculoVencimientoColor(vehiculo.fechaVencimientoHomologacion);
    final bool vencido = color == AppColors.error;
    final bool proximo = color != null && !vencido;
    return Tooltip(
      message: 'Vence el ${fichaFecha(vehiculo.fechaVencimientoHomologacion)}',
      child: FichaEstadoPill(
        text: vencido ? 'Vencido' : (proximo ? 'Próximo a vencer' : 'Vigente'),
        color: vencido ? AppColors.error : (proximo ? AppColors.warning : AppColors.success),
      ),
    );
  }
}
