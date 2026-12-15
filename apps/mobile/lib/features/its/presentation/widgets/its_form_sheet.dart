import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/its_vehiculo_cubit.dart';
import '../utils/its_formato.dart';
import 'its_form_campos.dart';
import 'its_form_secciones.dart';

/// Alta (sin [its]) o edición de una ITS del vehículo en una hoja inferior
Future<void> mostrarItsFormSheet(BuildContext context, {required String vehiculoId, VehiculoItsEntity? its}) {
  final ItsVehiculoCubit cubit = context.read<ItsVehiculoCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<ItsVehiculoCubit>.value(
      value: cubit,
      child: _ItsFormSheet(vehiculoId: vehiculoId, its: its, intervalo: cubit.state.intervaloMeses),
    ),
  );
}

class _ItsFormSheet extends StatefulWidget {
  const _ItsFormSheet({required this.vehiculoId, required this.its, required this.intervalo});

  final String vehiculoId;
  final VehiculoItsEntity? its;
  final int intervalo;

  @override
  State<_ItsFormSheet> createState() => _ItsFormSheetState();
}

class _ItsFormSheetState extends State<_ItsFormSheet> {
  late DateTime _fecha = widget.its?.fechaInspeccion ?? DateUtils.dateOnly(DateTime.now());
  late ItsResultado _resultado = widget.its?.resultado ?? ItsResultado.favorable;
  late DateTime? _vencimiento = widget.its == null
      ? vencimientoPropuesto(_fecha, widget.intervalo, _resultado)
      : widget.its!.fechaVencimiento;
  late List<ItsDeficiencia> _deficiencias = widget.its?.deficiencias ?? const <ItsDeficiencia>[];
  late final TextEditingController _entidad = TextEditingController(text: widget.its?.entidadCertificadora);
  late final TextEditingController _numero = TextEditingController(text: widget.its?.numeroCertificado);
  late final TextEditingController _observaciones = TextEditingController(text: widget.its?.observaciones);
  late final TextEditingController _intervalo = TextEditingController(text: '${widget.intervalo}');
  ItsAdjunto? _adjunto;

  /// true si el usuario ha tocado la fecha de vencimiento: ya no se recalcula sola
  bool _vencimientoManual = false;

  bool get _editando => widget.its != null;

  int? get _meses {
    final int? m = int.tryParse(_intervalo.text);
    return m != null && m >= 1 && m <= 120 ? m : null;
  }

  bool get _valido => _entidad.text.trim().isNotEmpty && _meses != null;

  @override
  void dispose() {
    _entidad.dispose();
    _numero.dispose();
    _observaciones.dispose();
    _intervalo.dispose();
    super.dispose();
  }

  /// Recalcula el vencimiento (fecha + intervalo) salvo que se haya editado a mano
  void _recalcular() {
    if (_resultado == ItsResultado.desfavorable) {
      _vencimiento = null;
    } else if (!_vencimientoManual) {
      _vencimiento = vencimientoPropuesto(_fecha, _meses ?? widget.intervalo, _resultado);
    }
  }

  void _cambiarFecha(DateTime f) => setState(() {
    _fecha = f;
    _recalcular();
  });

  void _cambiarResultado(ItsResultado r) => setState(() {
    _resultado = r;
    _recalcular();
  });

  void _cambiarVencimiento(DateTime f) => setState(() {
    _vencimiento = f;
    _vencimientoManual = true;
  });

  VehiculoItsEntity _datos() {
    final String numero = _numero.text.trim();
    final String obs = _observaciones.text.trim();
    final VehiculoItsEntity base =
        widget.its ??
        VehiculoItsEntity(
          id: '',
          vehiculoId: widget.vehiculoId,
          fechaInspeccion: _fecha,
          resultado: _resultado,
          entidadCertificadora: '',
        );
    return VehiculoItsEntity(
      id: base.id,
      vehiculoId: base.vehiculoId,
      fechaInspeccion: _fecha,
      resultado: _resultado,
      entidadCertificadora: _entidad.text.trim().toUpperCase(),
      numeroCertificado: numero.isEmpty ? null : numero,
      documentoPath: base.documentoPath,
      fechaVencimiento: _resultado == ItsResultado.desfavorable ? null : _vencimiento,
      deficiencias: _deficiencias,
      observaciones: obs.isEmpty ? null : obs,
    );
  }

  Future<void> _guardar() async {
    final ItsVehiculoCubit cubit = context.read<ItsVehiculoCubit>();
    final NavigatorState navigator = Navigator.of(context);
    final int meses = _meses!;
    String? error;
    if (meses != widget.intervalo) {
      error = await cubit.actualizarIntervalo(meses);
    }
    error ??= await cubit.guardar(_datos(), adjunto: _adjunto);
    if (!mounted) {
      return;
    }
    if (error == null) {
      navigator.pop();
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? (_editando ? 'ITS actualizada' : 'ITS registrada') : 'No se ha podido guardar',
      message: error ?? 'Los datos de la inspección se han guardado correctamente.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((ItsVehiculoCubit c) => c.state.guardando);
    return _Hoja(
      children: <Widget>[
        Text(_editando ? 'Editar ITS' : 'Registrar ITS', style: AppTextStyles.title),
        const SizedBox(height: 16),
        ItsCamposInspeccion(
          fecha: _fecha,
          resultado: _resultado,
          vencimiento: _vencimiento,
          intervalo: _intervalo,
          enabled: !guardando,
          onFecha: _cambiarFecha,
          onResultado: _cambiarResultado,
          onIntervalo: () => setState(_recalcular),
          onVencimiento: _cambiarVencimiento,
        ),
        const SizedBox(height: 12),
        ItsCamposCertificado(
          entidad: _entidad,
          numero: _numero,
          observaciones: _observaciones,
          deficiencias: _deficiencias,
          adjunto: _adjunto,
          tieneGuardado: widget.its?.documentoPath != null,
          enabled: !guardando,
          onEntidad: () => setState(() {}),
          onDeficiencias: (List<ItsDeficiencia> d) => setState(() => _deficiencias = d),
          onAdjunto: (ItsAdjunto? a) => setState(() => _adjunto = a),
        ),
        const SizedBox(height: 16),
        ItsFormBotones(editando: _editando, ocupado: guardando, onGuardar: _valido ? _guardar : null),
      ],
    );
  }
}

/// Contenedor de la hoja: zona segura inferior, margen sobre el teclado y scroll
class _Hoja extends StatelessWidget {
  const _Hoja({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
