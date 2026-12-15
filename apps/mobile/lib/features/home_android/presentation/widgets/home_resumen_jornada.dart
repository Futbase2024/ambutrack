import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/cronometro_arranque.dart';
import '../../../../core/widgets/loading/app_skeleton.dart';
import '../../../partes_diarios/domain/resumen_parte_diario.dart';
import '../../../partes_diarios/presentation/cubit/parte_diario_cubit.dart';
import '../../../registro_horario/domain/repositories/registro_horario_repository.dart';
import '../../../servicios/domain/repositories/traslados_repository.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Fila de 3 mini-estadísticas del día: servicios, realizados y tiempo fichado
///
/// Usa el mismo cálculo que el Parte diario para que las cifras coincidan.
class HomeResumenJornada extends StatelessWidget {
  const HomeResumenJornada({super.key, required this.personalId});

  final String personalId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ParteDiarioCubit>(
      create: (_) => ParteDiarioCubit(
        trasladosRepository: getIt<TrasladosRepository>(),
        registroRepository: getIt<RegistroHorarioRepository>(),
        personalId: personalId,
      )..cargar(),
      child: BlocBuilder<ParteDiarioCubit, ParteDiarioState>(
        builder: (BuildContext context, ParteDiarioState state) {
          if (state is ParteDiarioLoaded) {
            CronometroArranque.marcaUnaVez('Inicio: resumen de jornada pintado');
          }
          return switch (state) {
            ParteDiarioLoaded() => _ResumenVivo(estado: state),
            ParteDiarioError() => const SizedBox.shrink(),
            ParteDiarioLoading() => const _ResumenSkeleton(),
          };
        },
      ),
    );
  }
}

/// Recalcula el tiempo fichado cada minuto mientras la jornada está abierta
class _ResumenVivo extends StatefulWidget {
  const _ResumenVivo({required this.estado});

  final ParteDiarioLoaded estado;

  @override
  State<_ResumenVivo> createState() => _ResumenVivoState();
}

class _ResumenVivoState extends State<_ResumenVivo> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && widget.estado.resumen.jornadaAbierta) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _duracion(Duration d) {
    final int minutos = d.isNegative ? 0 : d.inMinutes;
    return '${minutos ~/ 60}h ${(minutos % 60).toString().padLeft(2, '0')}m';
  }

  @override
  Widget build(BuildContext context) {
    final ResumenParteDiario resumen = ResumenParteDiario.calcular(
      fichajes: widget.estado.fichajes,
      traslados: widget.estado.traslados,
      ahora: DateTime.now(),
    );

    return Row(
      children: <Widget>[
        _Metrica(valor: '${resumen.totalServicios}', etiqueta: 'Servicios hoy', color: AppColors.onSurface),
        const SizedBox(width: 8),
        _Metrica(valor: '${resumen.realizados}', etiqueta: 'Completados', color: AppColors.secondary),
        const SizedBox(width: 8),
        _Metrica(valor: _duracion(resumen.tiempoTrabajado), etiqueta: 'Horas fichadas', color: AppColors.primary),
      ],
    );
  }
}

/// Mini-estadística: cifra grande y etiqueta
class _Metrica extends StatelessWidget {
  const _Metrica({required this.valor, required this.etiqueta, required this.color});

  final String valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppTarjeta(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valor,
                maxLines: 1,
                style: AppTextStyles.title.copyWith(
                  color: color,
                  height: 26 / 20,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Esqueleto de la fila mientras carga
class _ResumenSkeleton extends StatelessWidget {
  const _ResumenSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Expanded(child: AppSkeleton(height: 74, radius: 12)),
        SizedBox(width: 8),
        Expanded(child: AppSkeleton(height: 74, radius: 12)),
        SizedBox(width: 8),
        Expanded(child: AppSkeleton(height: 74, radius: 12)),
      ],
    );
  }
}
