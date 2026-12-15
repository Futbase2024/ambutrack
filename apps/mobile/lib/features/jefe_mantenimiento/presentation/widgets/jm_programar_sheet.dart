import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../cubit/jm_planificar_cubit.dart';
import 'jm_programar_campos.dart';

/// Hoja "Programar mantenimiento": vehículo, tipo, fecha, franja, taller y aviso a tráfico
Future<void> mostrarProgramarSheet(BuildContext context) {
  final JmPlanificarCubit cubit = context.read<JmPlanificarCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<JmPlanificarCubit>.value(
      value: cubit,
      child: _ProgramarSheet(diaInicial: cubit.state.dia),
    ),
  );
}

class _ProgramarSheet extends StatefulWidget {
  const _ProgramarSheet({required this.diaInicial});

  final DateTime diaInicial;

  @override
  State<_ProgramarSheet> createState() => _ProgramarSheetState();
}

class _ProgramarSheetState extends State<_ProgramarSheet> {
  VehiculoEntity? _vehiculo;
  TipoCitaMantenimiento _tipo = TipoCitaMantenimiento.revision;
  TallerEntity? _taller;
  late DateTime _dia = widget.diaInicial;
  TimeOfDay _desde = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _hasta = const TimeOfDay(hour: 12, minute: 0);
  bool _avisar = true;

  DateTime _en(TimeOfDay t) => DateTime(_dia.year, _dia.month, _dia.day, t.hour, t.minute);
  bool get _franjaValida => _en(_hasta).isAfter(_en(_desde));
  bool get _valido => _vehiculo != null && _franjaValida;

  Future<void> _confirmar() async {
    final JmPlanificarCubit cubit = context.read<JmPlanificarCubit>();
    final NavigatorState navigator = Navigator.of(context);
    final String? error = await cubit.programar(
      vehiculo: _vehiculo!,
      tipo: _tipo,
      inicio: _en(_desde),
      fin: _en(_hasta),
      taller: _taller,
      avisarTrafico: _avisar,
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      navigator.pop();
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Cita programada' : 'No se ha podido programar',
      message: error ?? _mensajeOk(),
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  String _mensajeOk() {
    final String cuando = DateFormat("d 'de' MMMM", 'es').format(_dia);
    final String aviso = _avisar ? ' Se ha avisado al jefe de tráfico de que no estará disponible.' : '';
    return '${_tipo.nombre} de ${etiquetaVehiculo(_vehiculo!)} el $cuando, '
        '${_desde.format(context)}–${_hasta.format(context)}.$aviso';
  }

  @override
  Widget build(BuildContext context) {
    final JmPlanificarState state = context.watch<JmPlanificarCubit>().state;
    final bool g = state.guardando;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Cabecera(onCerrar: g ? null : () => Navigator.of(context).pop()),
            const SizedBox(height: 16),
            JmCampoVehiculo(
              vehiculos: state.vehiculos,
              valor: _vehiculo,
              onChanged: g ? null : (VehiculoEntity? v) => setState(() => _vehiculo = v),
            ),
            const SizedBox(height: 12),
            JmCampoTipoCita(valor: _tipo, onChanged: g ? null : (TipoCitaMantenimiento t) => setState(() => _tipo = t)),
            const SizedBox(height: 12),
            JmCampoFranja(
              dia: _dia,
              desde: _desde,
              hasta: _hasta,
              valida: _franjaValida,
              onDia: g ? null : (DateTime d) => setState(() => _dia = d),
              onDesde: g ? null : (TimeOfDay t) => setState(() => _desde = t),
              onHasta: g ? null : (TimeOfDay t) => setState(() => _hasta = t),
            ),
            const SizedBox(height: 12),
            JmCampoTaller(
              talleres: state.talleres,
              valor: _taller,
              onChanged: g ? null : (TallerEntity? t) => setState(() => _taller = t),
            ),
            const SizedBox(height: 4),
            CheckboxListTile(
              value: _avisar,
              onChanged: g ? null : (bool? v) => setState(() => _avisar = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primary,
              title: Text(
                'Avisar al jefe de tráfico de que el vehículo no estará disponible en esta franja',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: g || !_valido ? null : _confirmar,
              icon: const Icon(Icons.add),
              label: const Text('Confirmar cita'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.onCerrar});

  final VoidCallback? onCerrar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text('Programar mantenimiento', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        ),
        IconButton(onPressed: onCerrar, icon: const Icon(Icons.close_rounded), color: AppColors.onSurfaceMuted),
      ],
    );
  }
}
