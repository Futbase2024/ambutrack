import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/realtime/connection_status_indicator.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/traslados_bloc.dart';
import '../../cubit/servicios_dia_cubit.dart';

/// Cabecera fija de "Mis servicios": título, Histórico y tira de días
class ServiciosCabecera extends StatelessWidget {
  const ServiciosCabecera({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Mis servicios',
                      style: AppTextStyles.headline.copyWith(fontSize: 24, letterSpacing: -0.3, height: 30 / 24),
                    ),
                  ),
                  ConnectionStatusIndicator(connectionManager: context.read<TrasladosBloc>().connectionManager),
                  const SizedBox(width: 8),
                  const _BotonHistorico(),
                ],
              ),
            ),
            const _TiraDias(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// Botón secundario "Histórico"
class _BotonHistorico extends StatelessWidget {
  const _BotonHistorico();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => context.push('/servicios/historico'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        side: const BorderSide(color: AppColors.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.caption.copyWith(fontSize: 13),
      ),
      icon: const Icon(Icons.history_rounded, size: 18, color: AppColors.primary),
      label: const Text('Histórico'),
    );
  }
}

/// Tira horizontal de días: ayer, hoy y los 4 siguientes
class _TiraDias extends StatelessWidget {
  const _TiraDias();

  @override
  Widget build(BuildContext context) {
    final ServiciosDiaCubit cubit = context.read<ServiciosDiaCubit>();
    return BlocBuilder<ServiciosDiaCubit, ServiciosDiaState>(
      buildWhen: (ServiciosDiaState p, ServiciosDiaState c) => p.dia != c.dia,
      builder: (BuildContext context, ServiciosDiaState state) {
        return SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: cubit.diasVisibles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (BuildContext context, int i) {
              final DateTime dia = cubit.diasVisibles[i];
              return _DiaBoton(
                dia: dia,
                esHoy: dia == state.hoy,
                seleccionado: dia == state.dia,
                onTap: () => cubit.seleccionar(dia),
              );
            },
          ),
        );
      },
    );
  }
}

/// Botón de un día (56×56): abreviatura arriba y número abajo
class _DiaBoton extends StatelessWidget {
  const _DiaBoton({required this.dia, required this.esHoy, required this.seleccionado, required this.onTap});

  final DateTime dia;
  final bool esHoy;
  final bool seleccionado;
  final VoidCallback onTap;

  static const List<String> _dias = <String>['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    final Color texto = seleccionado ? Colors.white : AppColors.onSurface;
    final Color textoSuave = seleccionado ? Colors.white : AppColors.onSurfaceMuted;
    final BorderRadius radio = BorderRadius.circular(12);

    return Semantics(
      selected: seleccionado,
      button: true,
      child: Material(
        color: seleccionado ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radio,
          side: seleccionado ? BorderSide.none : const BorderSide(color: AppColors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radio,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(esHoy ? 'Hoy' : _dias[dia.weekday - 1], style: AppTextStyles.caption.copyWith(color: textoSuave)),
                  Text(
                    '${dia.day}',
                    style: AppTextStyles.subtitle.copyWith(
                      color: texto,
                      height: 20 / 16,
                      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
