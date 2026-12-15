import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../data/repositories/vestuario_repository_impl.dart';
import '../cubit/vestuario_cubit.dart';
import '../cubit/vestuario_state.dart';
import '../widgets/prendas_cuadricula.dart';
import '../widgets/vestuario_acciones.dart';
import 'vestuario_secciones_pages.dart';

/// Vestuario: prendas entregadas en cuadrícula + solicitar reposición
///
/// "Mis solicitudes" y "Mis tallas" se abren desde los iconos de la cabecera.
class VestuarioPage extends StatelessWidget {
  const VestuarioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.read<AuthBloc>().state;
    final String? idPersonal = auth is AuthAuthenticated ? auth.personal?.id : null;
    final String? nombre = auth is AuthAuthenticated ? auth.personal?.nombreCompleto.toUpperCase() : null;
    if (idPersonal == null) {
      return const Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            AppCabecera(titulo: 'Vestuario'),
            Expanded(
              child: SafeArea(
                top: false,
                child: AppEmptyState(icon: Icons.person_off_outlined, title: 'No hay sesión activa'),
              ),
            ),
          ],
        ),
      );
    }
    return BlocProvider<VestuarioCubit>(
      create: (_) => VestuarioCubit(VestuarioRepositoryImpl(), idPersonal: idPersonal)..cargar(),
      child: _VestuarioView(nombre: nombre),
    );
  }
}

class _VestuarioView extends StatelessWidget {
  const _VestuarioView({required this.nombre});

  final String? nombre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(
            titulo: 'Vestuario',
            subtitulo: nombre,
            acciones: const <Widget>[_BotonSolicitudes(), _BotonTallas()],
          ),
          const Expanded(child: SafeArea(top: false, bottom: false, child: _Contenido())),
          const _BotonSolicitar(),
        ],
      ),
    );
  }
}

/// Icono "Mis solicitudes" con contador de abiertas
class _BotonSolicitudes extends StatelessWidget {
  const _BotonSolicitudes();

  @override
  Widget build(BuildContext context) {
    final int abiertas = context.select<VestuarioCubit, int>((VestuarioCubit c) => c.state.solicitudesAbiertas);
    return IconButton(
      onPressed: () => abrirSolicitudesVestuario(context),
      tooltip: 'Mis solicitudes',
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Badge(
        isLabelVisible: abiertas > 0,
        label: Text('$abiertas'),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.receipt_long_outlined, color: AppColors.onSurface),
      ),
    );
  }
}

class _BotonTallas extends StatelessWidget {
  const _BotonTallas();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => abrirTallasVestuario(context),
      tooltip: 'Mis tallas',
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: const Icon(Icons.straighten, color: AppColors.onSurface),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido();

  @override
  Widget build(BuildContext context) {
    final VestuarioCubit cubit = context.read<VestuarioCubit>();
    return BlocBuilder<VestuarioCubit, VestuarioState>(
      builder: (BuildContext context, VestuarioState state) => switch (state.status) {
        VestuarioStatus.cargando => const AppListSkeleton(itemHeight: 110),
        VestuarioStatus.error => AppErrorState(
            title: 'No se pudo cargar tu vestuario',
            message: state.error ?? 'Inténtalo de nuevo.',
            onRetry: cubit.cargar,
          ),
        VestuarioStatus.listo => PrendasCuadricula(
            state: state,
            onRefrescar: cubit.cargar,
            onPrenda: (VestuarioEntity prenda) => abrirAccionesPrenda(context, prenda),
          ),
      },
    );
  }
}

/// Dock inferior fijo con "Solicitar reposición"
class _BotonSolicitar extends StatelessWidget {
  const _BotonSolicitar();

  @override
  Widget build(BuildContext context) {
    final bool listo = context.select<VestuarioCubit, bool>(
      (VestuarioCubit c) => c.state.status == VestuarioStatus.listo && !c.state.guardando,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: listo ? () => solicitarVestuario(context) : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.gray300,
                textStyle: AppTextStyles.subtitle,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.add_shopping_cart, size: 20),
              label: const Text('Solicitar reposición'),
            ),
          ),
        ),
      ),
    );
  }
}
