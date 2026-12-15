import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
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

/// Tira de días a todo el ancho: semana natural (lunes a domingo)
///
/// Los días se reparten el ancho disponible. Solo si no caben con un ancho
/// mínimo usable (pantallas muy estrechas) pasa a desplazarse en horizontal.
class _TiraDias extends StatelessWidget {
  const _TiraDias();

  static const double _separacion = 6;
  static const double _anchoMinimoDia = 44;
  static const double _margen = 16;

  @override
  Widget build(BuildContext context) {
    final ServiciosDiaCubit cubit = context.read<ServiciosDiaCubit>();
    return BlocBuilder<ServiciosDiaCubit, ServiciosDiaState>(
      buildWhen: (ServiciosDiaState p, ServiciosDiaState c) => p.dia != c.dia,
      builder: (BuildContext context, ServiciosDiaState state) {
        final List<DateTime> dias = cubit.diasVisibles;
        final List<Widget> botones = <Widget>[
          for (final DateTime dia in dias)
            _DiaBoton(
              dia: dia,
              esHoy: dia == state.hoy,
              seleccionado: dia == state.dia,
              onTap: () => cubit.seleccionar(dia),
            ),
        ];
        return SizedBox(
          height: 56,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double disponible = constraints.maxWidth - _margen * 2 - _separacion * (dias.length - 1);
              if (disponible / dias.length >= _anchoMinimoDia) {
                return _TiraAncha(botones: botones);
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: _margen),
                itemCount: botones.length,
                separatorBuilder: (_, _) => const SizedBox(width: _separacion),
                itemBuilder: (_, int i) => SizedBox(width: 56, child: botones[i]),
              );
            },
          ),
        );
      },
    );
  }
}

/// Días repartidos a partes iguales en todo el ancho
class _TiraAncha extends StatelessWidget {
  const _TiraAncha({required this.botones});

  final List<Widget> botones;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _TiraDias._margen),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < botones.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: _TiraDias._separacion),
            Expanded(child: botones[i]),
          ],
        ],
      ),
    );
  }
}

/// Botón de un día (alto 56, ancho según la tira): abreviatura arriba y número abajo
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                esHoy ? 'Hoy' : _dias[dia.weekday - 1],
                maxLines: 1,
                style: AppTextStyles.caption.copyWith(color: textoSuave),
              ),
              Text(
                '${dia.day}',
                maxLines: 1,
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
    );
  }
}
