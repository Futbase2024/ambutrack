import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/vestuario_cubit.dart';
import '../cubit/vestuario_state.dart';
import '../widgets/solicitudes_lista.dart';
import '../widgets/tallas_formulario.dart';
import '../widgets/vestuario_acciones.dart';

/// Abre "Mis solicitudes" compartiendo el cubit de Vestuario
void abrirSolicitudesVestuario(BuildContext context) => _abrir(context, const VestuarioSolicitudesPage());

/// Abre "Mis tallas" compartiendo el cubit de Vestuario
void abrirTallasVestuario(BuildContext context) => _abrir(context, const VestuarioTallasPage());

void _abrir(BuildContext context, Widget pagina) {
  final VestuarioCubit cubit = context.read<VestuarioCubit>();
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider<VestuarioCubit>.value(value: cubit, child: pagina),
    ),
  );
}

/// Solicitudes de vestuario del trabajador
class VestuarioSolicitudesPage extends StatelessWidget {
  const VestuarioSolicitudesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final VestuarioCubit cubit = context.read<VestuarioCubit>();
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          const AppCabecera(titulo: 'Mis solicitudes', subtitulo: 'Vestuario'),
          Expanded(
            child: SafeArea(
              top: false,
              child: BlocBuilder<VestuarioCubit, VestuarioState>(
                builder: (BuildContext context, VestuarioState state) => SolicitudesLista(
                  solicitudes: state.solicitudes,
                  onRefrescar: cubit.cargar,
                  onCancelar: (SolicitudVestuarioEntity s) => cancelarSolicitudVestuario(context, s),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tallas del trabajador para almacén
class VestuarioTallasPage extends StatelessWidget {
  const VestuarioTallasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final VestuarioCubit cubit = context.read<VestuarioCubit>();
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          const AppCabecera(titulo: 'Mis tallas', subtitulo: 'Vestuario'),
          Expanded(
            child: SafeArea(
              top: false,
              child: BlocBuilder<VestuarioCubit, VestuarioState>(
                buildWhen: (VestuarioState a, VestuarioState b) => a.guardando != b.guardando,
                builder: (BuildContext context, VestuarioState state) => TallasFormulario(
                  idPersonal: cubit.idPersonal,
                  tallas: state.tallas,
                  guardando: state.guardando,
                  onGuardar: (TallasPersonalEntity t) => guardarTallasVestuario(context, t),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
