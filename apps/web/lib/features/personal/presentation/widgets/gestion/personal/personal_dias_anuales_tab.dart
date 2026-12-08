import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_detail_panel.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/cupos_ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/cupos_ausencia_cubit.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/common/personal_gestion_common.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/cupo_ausencia_form_dialog.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_dias_anuales_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pestaña "Días anuales" de la ficha del empleado: saldo por motivo
/// (vacaciones, asuntos propios...) y ajuste por año
class PersonalDiasAnualesTab extends StatelessWidget {
  const PersonalDiasAnualesTab({required this.personalId, required this.nombre, super.key});

  final String personalId;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CuposAusenciaCubit>(
      create: (BuildContext _) => CuposAusenciaCubit(
        getIt<CuposAusenciaRepository>(),
        getIt<TipoAusenciaRepository>(),
        getIt<RoleService>(),
        personalId,
      )..iniciar(),
      child: BlocBuilder<CuposAusenciaCubit, CuposAusenciaState>(
        builder: (BuildContext context, CuposAusenciaState state) {
          final CuposAusenciaCubit cubit = context.read<CuposAusenciaCubit>();
          return GestionDetailBody(
            children: <Widget>[
              DiasAnualesSelectorAnio(
                anio: state.anio,
                onCambiar: state.cargando ? null : cubit.cargar,
              ),
              const GestionDetailSection(title: 'Saldo por motivo (días laborables)'),
              if (state.cargando)
                const GestionDetailLoading()
              else if (state.saldos.isEmpty)
                GestionDetailMessage(state.error ?? 'Ningún motivo tiene días asignados este año.')
              else ...<Widget>[
                const DiasAnualesFila.cabecera(),
                for (final SaldoAusenciaEntity s in state.saldos)
                  DiasAnualesFila(
                    saldo: s,
                    onEditar: state.puedeEditar ? () => mostrarCupoAusenciaForm(context, nombre: nombre, saldo: s) : null,
                    onRestablecer: state.puedeEditar && s.ajustado ? () => _restablecer(context, s) : null,
                  ),
              ],
              if (state.puedeEditar && !state.cargando && state.tiposSinCupo.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: GestionDetailEditButton(
                      label: 'Añadir motivo',
                      onPressed: () => mostrarCupoAusenciaForm(context, nombre: nombre),
                    ),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Por defecto vale el valor de la empresa (Ausencias › Días convenio). '
                  '"Ajustado" = valor propio de este trabajador para el año.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.gray500, height: 1.4),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _restablecer(BuildContext context, SaldoAusenciaEntity saldo) async {
    final CuposAusenciaCubit cubit = context.read<CuposAusenciaCubit>();
    final bool? ok = await showSimpleConfirmationDialog(
      context: context,
      title: 'Restablecer días',
      message: '¿Quitar el ajuste de ${saldo.nombre} ${cubit.state.anio} de ${nombre.toUpperCase()}?\n\n'
          'Volverá a valer el valor por defecto de la empresa.',
      confirmText: 'Restablecer',
      icon: Icons.restart_alt,
    );
    if (ok != true) {
      return;
    }
    await cubit.restablecer(saldo.idTipoAusencia);
    if (!context.mounted) {
      return;
    }
    final bool bien = cubit.state.operacion == CupoOperacion.restablecido;
    await showResultDialog(
      context: context,
      title: bien ? 'Días restablecidos' : 'No se pudo restablecer',
      message: bien ? 'Se aplica el valor por defecto de la empresa.' : (cubit.state.error ?? 'Error desconocido'),
      type: bien ? ResultType.success : ResultType.error,
    );
  }
}
