import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/jm_inicio_cubit.dart';
import '../utils/jm_resumen_flota.dart';
import '../widgets/jm_comunes.dart';
import '../widgets/jm_inicio_secciones.dart';

/// Inicio del modo Jefe de Mantenimiento
class JmInicioPage extends StatelessWidget {
  const JmInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmInicioCubit>(create: (_) => getIt<JmInicioCubit>()..cargar(), child: const _JmInicioView());
  }
}

class _JmInicioView extends StatelessWidget {
  const _JmInicioView();

  String _nombre(AuthState auth) {
    if (auth is! AuthAuthenticated) {
      return '';
    }
    final String nombre = auth.personal?.nombreCompleto ?? auth.user.nombreCompleto ?? '';
    return nombre.trim().split(' ').first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final String nombre = _nombre(context.watch<AuthBloc>().state);
    final String fecha = DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now());
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          AppCabecera(
            titulo: nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
            subtitulo: 'Mantenimiento · $fecha',
            mostrarAtras: false,
            acciones: const <Widget>[SelectorModoChip()],
          ),
          Expanded(
            child: BlocBuilder<JmInicioCubit, JmInicioState>(
              builder: (BuildContext context, JmInicioState state) {
                final JmInicioCubit cubit = context.read<JmInicioCubit>();
                return JmCargaView(
                  carga: state.resumen != null ? JmCarga.listo : state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Contenido(resumen: state.resumen),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.resumen});

  final JmResumenFlota? resumen;

  @override
  Widget build(BuildContext context) {
    final JmResumenFlota? r = resumen;
    if (r == null) {
      return const SizedBox.shrink();
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        JmIndicadores(resumen: r),
        const SizedBox(height: 16),
        JmUrgentesSeccion(urgentes: r.urgentes),
        const SizedBox(height: 16),
        JmVencimientosSeccion(vencimientos: r.vencimientos),
        const SizedBox(height: 16),
        JmMaterialSeccion(material: r.material),
      ],
    );
  }
}
