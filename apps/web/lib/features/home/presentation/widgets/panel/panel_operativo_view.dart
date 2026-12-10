import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_cubit.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_state.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/alertas_caducidad_card.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/cobertura_cuadrante_card.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/estado_flota_card.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_kpi_row.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_page_header.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/proximos_servicios_card.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/servicios_por_hora_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ancho a partir del cual el panel usa dos columnas (8 + 4)
const double _kAnchoDosColumnas = 1200;

/// Panel de control operativo (dashboard de los roles que gestionan servicios)
class PanelOperativoView extends StatelessWidget {
  const PanelOperativoView({required this.onActualizar, this.avisos, this.extra, super.key});

  /// Recarga también los datos del dashboard general (popups, KPI por rol)
  final VoidCallback onActualizar;

  /// Widget invisible que gestiona los popups de agenda y mantenimiento
  final Widget? avisos;

  /// Tarjeta adicional de la columna derecha (p. ej. ITS y solicitudes según el rol)
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PanelOperativoCubit>(
      create: (BuildContext _) => getIt<PanelOperativoCubit>()..cargar(),
      child: _PanelContenido(onActualizar: onActualizar, avisos: avisos, extra: extra),
    );
  }
}

class _PanelContenido extends StatelessWidget {
  const _PanelContenido({required this.onActualizar, this.avisos, this.extra});

  final VoidCallback onActualizar;
  final Widget? avisos;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.watch<AuthBloc>().state;
    final String? empresa = auth is AuthAuthenticated ? auth.user.empresaNombre : null;
    return BlocBuilder<PanelOperativoCubit, PanelOperativoState>(
      builder: (BuildContext context, PanelOperativoState state) {
        final PanelOperativoDatos? datos = state.datos;
        void actualizar() {
          onActualizar();
          context.read<PanelOperativoCubit>().cargar();
        }

        // Los avisos van fuera del ListView para que no se destruyan al hacer scroll
        return ColoredBox(
          color: AppColors.surfacePage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (avisos != null) avisos!,
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: <Widget>[
                    PanelPageHeader(
                      serviciosHoy: datos?.kpis.serviciosHoy,
                      empresa: empresa,
                      actualizando: state.cargando,
                      onActualizar: actualizar,
                    ),
                    const SizedBox(height: 24),
                    if (datos != null)
                      _PanelCuerpo(datos: datos, extra: extra)
                    else if (state.status == PanelOperativoStatus.error)
                      _PanelError(mensaje: state.error ?? '', onReintentar: actualizar)
                    else
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(child: AppLoadingIndicator(message: 'Cargando panel operativo...', size: 100)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PanelCuerpo extends StatelessWidget {
  const _PanelCuerpo({required this.datos, this.extra});

  final PanelOperativoDatos datos;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final List<Widget> izquierda = <Widget>[
      ServiciosPorHoraCard(tramos: datos.tramos, ahora: datos.calculadoA),
      ProximosServiciosCard(traslados: datos.proximos, ahora: datos.calculadoA),
    ];
    final List<Widget> derecha = <Widget>[
      EstadoFlotaCard(flota: datos.flota),
      const AlertasCaducidadCard(),
      if (extra != null) extra!,
      CoberturaCuadranteCard(cobertura: datos.cobertura),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PanelKpiRow(kpis: datos.kpis),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            if (c.maxWidth < _kAnchoDosColumnas) {
              return _Columna(children: <Widget>[...izquierda, ...derecha]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(flex: 8, child: _Columna(children: izquierda)),
                const SizedBox(width: 24),
                Expanded(flex: 4, child: _Columna(children: derecha)),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Columna de tarjetas separadas 24 px
class _Columna extends StatelessWidget {
  const _Columna({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 24),
          children[i],
        ],
      ],
    );
  }
}

class _PanelError extends StatelessWidget {
  const _PanelError({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.errorSoft, shape: BoxShape.circle),
            child: const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          ),
          const SizedBox(height: 16),
          Text('No se pudo cargar el panel operativo', style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onReintentar, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
