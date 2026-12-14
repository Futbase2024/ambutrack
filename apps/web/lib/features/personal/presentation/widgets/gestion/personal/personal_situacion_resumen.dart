import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/cupos_ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/gestion/ausencia_gestion_columns.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/documento_personal_repository.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/situacion_personal_cubit.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_situacion_lineas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resumen de la situación de [persona]: hoy, próximas ausencias, vacaciones,
/// contrato y documentos. Con [onRegistrarAusencia] muestra el botón para registrar una.
class PersonalSituacionResumen extends StatelessWidget {
  const PersonalSituacionResumen({required this.persona, this.onRegistrarAusencia, super.key});

  final PersonalEntity persona;

  /// Abre el formulario de ausencia; al terminar se recarga el resumen
  final Future<void> Function()? onRegistrarAusencia;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SituacionPersonalCubit>(
      key: ValueKey<String>(persona.id),
      create: (BuildContext _) => SituacionPersonalCubit(
        getIt<AusenciaRepository>(),
        getIt<TipoAusenciaRepository>(),
        getIt<CuposAusenciaRepository>(),
        getIt<DocumentoPersonalRepository>(),
        persona.id,
      )..cargar(),
      child: _ResumenView(persona: persona, onRegistrarAusencia: onRegistrarAusencia),
    );
  }
}

class _ResumenView extends StatelessWidget {
  const _ResumenView({required this.persona, required this.onRegistrarAusencia});

  final PersonalEntity persona;
  final Future<void> Function()? onRegistrarAusencia;

  Future<void> _registrar(BuildContext context) async {
    await onRegistrarAusencia!();
    if (context.mounted) {
      await context.read<SituacionPersonalCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SituacionPersonalCubit, SituacionPersonalState>(
      builder: (BuildContext context, SituacionPersonalState s) {
        if (s.cargando) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        }
        if (s.error != null) {
          return SituacionLinea(icon: Icons.error_outline, color: AppColors.error, texto: s.error!);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SituacionHoyLinea(persona: persona, estado: s),
            _Proximas(estado: s),
            SituacionVacacionesLinea(saldo: s.vacaciones),
            SituacionContratoLinea(persona: persona),
            SituacionDocumentosLineas(documentos: s.documentosAviso),
            if (onRegistrarAusencia != null && persona.activo)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    onPressed: () => _registrar(context),
                    icon: const Icon(Icons.event_busy_outlined, size: 16),
                    label: const Text('Registrar ausencia'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.gray300),
                      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Próximas ausencias (pendientes o aprobadas)
class _Proximas extends StatelessWidget {
  const _Proximas({required this.estado});

  final SituacionPersonalState estado;

  @override
  Widget build(BuildContext context) {
    if (estado.proximas.isEmpty) {
      return const SituacionLinea(
        icon: Icons.event_available_outlined,
        color: AppColors.gray400,
        titulo: 'Próximas',
        texto: 'Sin ausencias previstas',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final AusenciaEntity a in estado.proximas)
          SituacionLinea(
            icon: Icons.event_outlined,
            color: tipoAusenciaColor(estado.tipos[a.idTipoAusencia]),
            titulo: 'Próxima',
            texto: situacionAusenciaTexto(a, estado.tipos[a.idTipoAusencia]),
          ),
      ],
    );
  }
}

/// "Vacaciones · 01/01/2027 – 12/01/2027 (pendiente)"
String situacionAusenciaTexto(AusenciaEntity a, TipoAusenciaEntity? tipo) {
  final String rango = SituacionFechas.rango(a.fechaInicio, a.fechaFin);
  final String pendiente = a.estado == EstadoAusencia.pendiente ? ' (pendiente de aprobar)' : '';
  return '${tipo?.nombre ?? 'Ausencia'} · $rango$pendiente';
}
