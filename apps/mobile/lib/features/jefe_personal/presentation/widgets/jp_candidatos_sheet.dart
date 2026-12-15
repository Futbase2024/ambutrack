import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../cubit/jp_candidatos_cubit.dart';
import '../cubit/jp_carga_state.dart';
import 'jp_formato.dart';

/// Hoja "Asignar personal": candidatos para un hueco. Devuelve el elegido o null.
Future<CandidatoHuecoEntity?> elegirCandidatoHueco(
  BuildContext context, {
  required DateTime fecha,
  required CoberturaFranjaEntity franja,
  required HuecoDotacionEntity hueco,
}) {
  final String? horario = franja.horario;
  final String titulo = <String?>[
    hueco.dotacion,
    '${franja.franja.etiqueta} ${JpFormato.diaMes(fecha)}${horario == null ? '' : ' · $horario'}',
  ].whereType<String>().join(' · ');
  return showModalBottomSheet<CandidatoHuecoEntity>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (BuildContext _) => BlocProvider<JpCandidatosCubit>(
      create: (_) =>
          getIt<JpCandidatosCubit>()..cargar(fecha: fecha, franja: franja.franja, dotacionId: hueco.dotacionId),
      child: _CandidatosSheet(subtitulo: titulo),
    ),
  );
}

class _CandidatosSheet extends StatelessWidget {
  const _CandidatosSheet({required this.subtitulo});

  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Asignar personal', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
                        Text(subtitulo, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Flexible(child: _CandidatosLista()),
            ],
          ),
        ),
      ),
    );
  }
}

class _CandidatosLista extends StatelessWidget {
  const _CandidatosLista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpCandidatosCubit, JpCargaState<List<CandidatoHuecoEntity>>>(
      builder: (BuildContext context, JpCargaState<List<CandidatoHuecoEntity>> state) {
        final List<CandidatoHuecoEntity>? lista = state.datos;
        if (lista == null && state.cargando) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (lista == null) {
          return AppErrorState(message: state.error ?? 'No se pudo cargar el personal disponible');
        }
        if (lista.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No hay nadie disponible: todos tienen turno, vacaciones o ausencia ese día.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
            ),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (BuildContext context, int i) => _CandidatoFila(candidato: lista[i], destacado: i == 0),
        );
      },
    );
  }
}

class _CandidatoFila extends StatelessWidget {
  const _CandidatoFila({required this.candidato, required this.destacado});

  final CandidatoHuecoEntity candidato;

  /// El más idóneo se resalta en azul
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final CandidatoHuecoEntity c = candidato;
    final String detalle = <String?>[
      'Idoneidad ${c.idoneidad}%',
      c.base,
      c.descansoOk ? 'Descanso OK' : 'Sin 12 h de descanso',
      if (c.turnosSemana > 0) '${c.turnosSemana} turnos esta semana',
    ].whereType<String>().join(' · ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: destacado ? AppColors.primarySoft.withValues(alpha: 0.5) : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: destacado ? AppColors.primary.withValues(alpha: 0.3) : AppColors.outline),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(JpFormato.mayus(c.nombre), style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                Text(
                  detalle,
                  style: AppTextStyles.caption.copyWith(color: c.descansoOk ? AppColors.onSurface : AppColors.warning),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (destacado)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(c),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Asignar'),
            )
          else
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(c),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onSurface,
                backgroundColor: AppColors.surfaceCard,
                side: const BorderSide(color: AppColors.outline),
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Asignar'),
            ),
        ],
      ),
    );
  }
}
