import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_cubit.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_state.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_cabecera.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_resumen_panel.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_vista_anio.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_vista_mes.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/pdf/calendario_laboral_pdf.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_bloc.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Calendario laboral de un trabajador: cabecera, calendario (mes/año) y totales
class CalendarioLaboralView extends StatelessWidget {
  const CalendarioLaboralView({super.key});

  /// Por debajo de este ancho el panel de totales pasa debajo del calendario
  static const double anchoCompacto = 1000;

  @override
  Widget build(BuildContext context) {
    // Turno creado, editado o borrado desde el calendario → recargar el año
    return BlocListener<TurnosBloc, TurnosState>(
      listenWhen: (TurnosState _, TurnosState s) => s is TurnoCreated || s is TurnoUpdated || s is TurnoDeleted,
      listener: (BuildContext context, TurnosState _) => context.read<CalendarioLaboralCubit>().recargar(),
      child: BlocBuilder<CalendarioLaboralCubit, CalendarioLaboralState>(
        builder: (BuildContext context, CalendarioLaboralState state) {
          final bool listo = state.persona != null && !state.cargando && state.dias.isNotEmpty;
          final bool estrecha = MediaQuery.sizeOf(context).width < CalendarioLaboralView.anchoCompacto;
          return Padding(
            padding: EdgeInsets.all(estrecha ? 12 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('Calendario laboral', style: AppTypography.pageTitle),
                Text(
                  'Turnos, libranzas, ausencias, festivos y horas fichadas de cada trabajador',
                  style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
                ),
                const SizedBox(height: 16),
                CalendarioCabecera(state: state, onImprimir: listo ? () => _imprimir(state) : null),
                const SizedBox(height: 16),
                Expanded(child: _Contenido(state: state)),
              ],
            ),
          );
        },
      ),
    );
  }

  static Future<void> _imprimir(CalendarioLaboralState s) {
    return CalendarioLaboralPdf(
      persona: s.persona!,
      anio: s.anio,
      mes: s.vista == VistaCalendario.mes ? s.mes : null,
      dias: s.dias,
      saldos: s.saldos,
    ).imprimir();
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final CalendarioLaboralState state;

  @override
  Widget build(BuildContext context) {
    final CalendarioLaboralState s = state;
    if (s.error != null && s.dias.isEmpty) {
      return _Aviso(icono: Icons.error_outline, color: AppColors.error, texto: s.error!);
    }
    if (s.persona == null) {
      return const _Aviso(
        icono: Icons.person_search_outlined,
        color: AppColors.primary,
        texto: 'Selecciona un trabajador para ver su calendario laboral',
      );
    }
    if (s.cargando || s.dias.isEmpty) {
      return const Center(child: AppLoadingIndicator(message: 'Cargando calendario…'));
    }
    final DateTime ahora = DateTime.now();
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final bool mes = s.vista == VistaCalendario.mes;
    final Widget calendario = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray200),
      ),
      child: mes
          ? CalendarioVistaMes(dias: s.diasDelMes, hoy: hoy)
          : CalendarioVistaAnio(
              anio: s.anio,
              dias: s.dias,
              hoy: hoy,
              onMes: context.read<CalendarioLaboralCubit>().abrirMes,
            ),
    );
    final String periodo = mes ? '${CalendarioEstilo.meses[s.mes - 1]} ${s.anio}' : 'Año ${s.anio}';
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth < CalendarioLaboralView.anchoCompacto) {
          // Estrecho: todo en una columna con scroll, totales debajo
          return ListView(
            children: <Widget>[
              calendario,
              const SizedBox(height: 12),
              CalendarioResumenPanel(
                periodo: periodo,
                anio: s.anio,
                resumen: s.resumen,
                saldos: s.saldos,
                compacto: true,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: calendario),
            const SizedBox(width: 16),
            CalendarioResumenPanel(periodo: periodo, anio: s.anio, resumen: s.resumen, saldos: s.saldos),
          ],
        );
      },
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.color, required this.texto});

  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icono, size: 48, color: color),
          ),
          const SizedBox(height: 16),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.gray700),
          ),
        ],
      ),
    );
  }
}
