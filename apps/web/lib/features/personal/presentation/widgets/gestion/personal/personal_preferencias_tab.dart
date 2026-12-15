import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_detail_panel.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/preferencia_turno_cubit.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/common/personal_gestion_common.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/preferencia_turno_form_dialog.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/preferencias_turno_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "Preferencias" de la ficha del empleado: preferencias de turno que
/// usa la generación automática del cuadrante
class PersonalPreferenciasTab extends StatelessWidget {
  const PersonalPreferenciasTab({required this.personalId, required this.nombre, super.key});

  final String personalId;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PreferenciaTurnoCubit>(
      create: (BuildContext _) =>
          PreferenciaTurnoCubit(getIt<PreferenciasTurnoRepository>(), getIt<RoleService>(), personalId)..cargar(),
      child: BlocBuilder<PreferenciaTurnoCubit, PreferenciaTurnoState>(
        builder: (BuildContext context, PreferenciaTurnoState state) {
          if (state.cargando) {
            return const GestionDetailLoading();
          }
          final PreferenciaTurnoEntity? p = state.preferencia;
          return GestionDetailBody(
            children: <Widget>[
              if (state.error != null && p == null) GestionDetailMessage(state.error!),
              const GestionDetailSection(title: 'Generación automática del cuadrante'),
              if (p == null)
                const GestionDetailMessage('Sin preferencias: se le puede asignar cualquier turno y día.')
              else
                _Resumen(preferencia: p),
              if (state.puedeEditar) _Acciones(nombre: nombre, tiene: p != null),
            ],
          );
        },
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.preferencia});

  final PreferenciaTurnoEntity preferencia;

  static const List<String> _letras = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final PreferenciaTurnoEntity p = preferencia;
    final List<int> dias = List<int>.of(p.diasSemanaPreferidos)..sort();
    return Column(
      children: <Widget>[
        GestionDetailField(label: 'Turno', value: p.tipoTurnoPreferido?.nombre ?? 'Cualquiera'),
        GestionDetailField(
          label: 'Días',
          value: dias.isEmpty ? 'Cualquiera' : dias.map((int d) => _letras[d - 1]).join(' · '),
        ),
        GestionDetailField(
          label: 'Máx. semanal',
          value: p.horasMaximasSemanales == null ? 'Solo el límite legal' : '${p.horasMaximasSemanales} h',
        ),
        GestionDetailField(label: 'Estado', value: p.activo ? 'Activa' : 'Inactiva (se ignora)'),
        if (p.observaciones?.isNotEmpty ?? false) GestionDetailField(label: 'Observaciones', value: p.observaciones),
      ],
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({required this.nombre, required this.tiene});

  final String nombre;
  final bool tiene;

  Future<void> _quitar(BuildContext context) async {
    final PreferenciaTurnoCubit cubit = context.read<PreferenciaTurnoCubit>();
    final bool? ok = await showSimpleConfirmationDialog(
      context: context,
      title: 'Quitar preferencias',
      message: '¿Quitar las preferencias de turno de ${nombre.toUpperCase()}?\n\n'
          'La generación automática podrá asignarle cualquier turno y día.',
      confirmText: 'Quitar',
      icon: Icons.delete_outline,
    );
    if (ok != true) {
      return;
    }
    await cubit.borrar();
    if (!context.mounted) {
      return;
    }
    final bool bien = cubit.state.operacion == PreferenciaTurnoOperacion.borrada;
    await showResultDialog(
      context: context,
      title: bien ? 'Preferencias quitadas' : 'No se pudieron quitar',
      message: bien ? 'Se han borrado las preferencias de turno.' : (cubit.state.error ?? 'Error desconocido'),
      type: bien ? ResultType.success : ResultType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          GestionDetailEditButton(
            label: tiene ? 'Editar' : 'Añadir preferencias',
            onPressed: () => mostrarPreferenciaTurnoForm(context, nombre: nombre),
          ),
          if (tiene) GestionDetailDeleteButton(onPressed: () => _quitar(context)),
        ],
      ),
    );
  }
}
