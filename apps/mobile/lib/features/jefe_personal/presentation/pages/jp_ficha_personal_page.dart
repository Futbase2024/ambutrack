import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_carga_state.dart';
import '../cubit/jp_ficha_cubit.dart';
import '../widgets/jp_comunes.dart';
import '../widgets/jp_ficha_secciones.dart';
import '../widgets/jp_formato.dart';

/// Ficha de un trabajador (solo consulta) — modo Jefe de Personal
class JpFichaPersonalPage extends StatelessWidget {
  const JpFichaPersonalPage({super.key, required this.personal});

  final PersonalEstadoEntity personal;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JpFichaCubit>(
      create: (_) => getIt<JpFichaCubit>()..cargar(personal.personalId),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            AppCabecera(titulo: JpFormato.mayus(personal.nombreCompleto), subtitulo: personal.categoria),
            Expanded(
              child: SafeArea(
                top: false,
                child: BlocBuilder<JpFichaCubit, JpCargaState<JpFichaDatos>>(
                  builder: (BuildContext context, JpCargaState<JpFichaDatos> state) {
                    final JpFichaDatos? d = state.datos;
                    if (d == null && state.cargando) {
                      return const AppListSkeleton(items: 3);
                    }
                    if (d == null) {
                      return AppErrorState(
                        message: state.error ?? 'No se pudo cargar la ficha',
                        onRetry: () => context.read<JpFichaCubit>().cargar(personal.personalId),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: <Widget>[
                        JpFichaContacto(personal: personal),
                        const JpSeccionTitulo('Saldos de días'),
                        JpFichaSaldos(saldos: d.saldos),
                        const JpSeccionTitulo('Últimos fichajes'),
                        JpFichaFichajes(fichajes: d.ficha.fichajes),
                        const JpSeccionTitulo('Documentos por caducar'),
                        JpFichaDocumentos(documentos: d.ficha.documentos),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Se muestra si se llega a la ficha sin trabajador (p. ej. al restaurar la ruta)
class JpFichaNoDisponiblePage extends StatelessWidget {
  const JpFichaNoDisponiblePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(titulo: 'Ficha'),
          Expanded(
            child: SafeArea(
              top: false,
              child: AppEmptyState(
                icon: Icons.person_off_outlined,
                title: 'Ficha no disponible',
                message: 'Vuelve a la plantilla y elige un trabajador.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
