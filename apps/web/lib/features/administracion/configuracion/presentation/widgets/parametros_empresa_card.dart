import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/forms/app_text_field.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/administracion/configuracion/presentation/cubit/parametros_empresa_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Tarjeta de parámetros de funcionamiento de la empresa; editable solo por administración
class ParametrosEmpresaCard extends StatelessWidget {
  const ParametrosEmpresaCard({required this.editable, super.key});

  final bool editable;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Cabecera(editable: editable),
          Padding(
            padding: const EdgeInsets.all(14),
            child: BlocBuilder<ParametrosEmpresaCubit, ParametrosEmpresaState>(
              builder: (BuildContext context, ParametrosEmpresaState state) {
                final ParametrosEmpresaEntity? p = state.parametros;
                if (state.cargando && p == null) {
                  return const AppLoadingIndicator(message: 'Cargando parámetros...');
                }
                if (p == null) {
                  return Text(
                    state.error ?? 'No se pudieron cargar los parámetros.',
                    style: const TextStyle(fontSize: 13, color: AppColors.error),
                  );
                }
                return _FormularioParametros(parametros: p, editable: editable, guardando: state.guardando);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.editable});

  final bool editable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.gray50,
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.tune, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Parámetros de la empresa',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
          ),
          if (!editable) const Icon(Icons.lock_outline, size: 16, color: AppColors.gray500),
        ],
      ),
    );
  }
}

class _FormularioParametros extends StatefulWidget {
  const _FormularioParametros({required this.parametros, required this.editable, required this.guardando});

  final ParametrosEmpresaEntity parametros;
  final bool editable;
  final bool guardando;

  @override
  State<_FormularioParametros> createState() => _FormularioParametrosState();
}

class _FormularioParametrosState extends State<_FormularioParametros> {
  late final TextEditingController _bajo = TextEditingController(text: '${widget.parametros.oxigenoUmbralBajoPct}');
  late final TextEditingController _medio = TextEditingController(text: '${widget.parametros.oxigenoUmbralMedioPct}');
  late final TextEditingController _adelanto = TextEditingController(text: '${widget.parametros.rutaAdelantoMin}');
  late final TextEditingController _margen = TextEditingController(text: '${widget.parametros.rutaMargenRetrasoMin}');
  late final TextEditingController _parada = TextEditingController(text: '${widget.parametros.rutaParadaMin}');
  late final TextEditingController _camilla = TextEditingController(text: '${widget.parametros.rutaParadaCamillaMin}');

  @override
  void dispose() {
    _bajo.dispose();
    _medio.dispose();
    _adelanto.dispose();
    _margen.dispose();
    _parada.dispose();
    _camilla.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final ParametrosEmpresaEntity nuevos = widget.parametros.copyWith(
      oxigenoUmbralBajoPct: int.tryParse(_bajo.text) ?? -1,
      oxigenoUmbralMedioPct: int.tryParse(_medio.text) ?? -1,
      rutaAdelantoMin: int.tryParse(_adelanto.text) ?? -1,
      rutaMargenRetrasoMin: int.tryParse(_margen.text) ?? -1,
      rutaParadaMin: int.tryParse(_parada.text) ?? -1,
      rutaParadaCamillaMin: int.tryParse(_camilla.text) ?? -1,
    );
    final String? error = await context.read<ParametrosEmpresaCubit>().guardar(nuevos);
    if (!mounted) {
      return;
    }
    await showResultDialog(
      context: context,
      title: error == null ? 'Parámetros actualizados' : 'No se han guardado los parámetros',
      message: error ??
          'Los nuevos umbrales de oxígeno se aplican desde ahora en la app móvil, la ficha de vehículo y la '
              'vista de oxígeno de la flota. Los de la ruta compartida, en el próximo cálculo de ruta.',
      type: error == null ? ResultType.success : ResultType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _CampoNumero(
          controller: _bajo,
          label: 'Oxígeno bajo (%)',
          hint: 'Por defecto ${ParametrosEmpresaEntity.porDefectoOxigenoBajo}',
          enabled: widget.editable,
        ),
        const SizedBox(height: 12),
        _CampoNumero(
          controller: _medio,
          label: 'Aviso de oxígeno (%)',
          hint: 'Por defecto ${ParametrosEmpresaEntity.porDefectoOxigenoMedio}',
          enabled: widget.editable,
        ),
        const SizedBox(height: 8),
        const Text(
          'Una botella al nivel de "oxígeno bajo" o menos se pide sola a farmacia al registrar la lectura en el '
          'móvil. Hasta el nivel de aviso se muestra en ámbar.',
          style: TextStyle(fontSize: 11.5, height: 1.35, color: AppColors.gray500),
        ),
        const SizedBox(height: 16),
        _ParametrosRuta(
          adelanto: _adelanto,
          margen: _margen,
          parada: _parada,
          camilla: _camilla,
          enabled: widget.editable,
        ),
        if (widget.editable) ...<Widget>[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              onPressed: widget.guardando ? null : _guardar,
              isLoading: widget.guardando,
              label: 'Actualizar',
              icon: Icons.save,
            ),
          ),
        ],
      ],
    );
  }
}

class _CampoNumero extends StatelessWidget {
  const _CampoNumero({
    required this.controller,
    required this.label,
    required this.hint,
    required this.enabled,
    this.digitos = 2,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final bool enabled;
  final int digitos;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      label: label,
      hint: hint,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(digitos),
      ],
    );
  }
}

/// Parámetros de la ruta compartida (varios pacientes a la vez en un vehículo)
class _ParametrosRuta extends StatelessWidget {
  const _ParametrosRuta({
    required this.adelanto,
    required this.margen,
    required this.parada,
    required this.camilla,
    required this.enabled,
  });

  final TextEditingController adelanto;
  final TextEditingController margen;
  final TextEditingController parada;
  final TextEditingController camilla;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Ruta compartida',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray800),
        ),
        const SizedBox(height: 8),
        _CampoNumero(
          controller: adelanto,
          label: 'Adelanto máximo de recogida (min)',
          hint: 'Por defecto ${ParametrosEmpresaEntity.porDefectoRutaAdelanto}',
          enabled: enabled,
          digitos: 3,
        ),
        const SizedBox(height: 12),
        _CampoNumero(
          controller: margen,
          label: 'Margen de retraso sobre la cita (min)',
          hint: 'Por defecto ${ParametrosEmpresaEntity.porDefectoRutaMargen}',
          enabled: enabled,
        ),
        const SizedBox(height: 12),
        _CampoNumero(
          controller: parada,
          label: 'Tiempo por parada (min)',
          hint: 'Por defecto ${ParametrosEmpresaEntity.porDefectoRutaParada}',
          enabled: enabled,
        ),
        const SizedBox(height: 12),
        _CampoNumero(
          controller: camilla,
          label: 'Tiempo por parada con camilla (min)',
          hint: 'Por defecto ${ParametrosEmpresaEntity.porDefectoRutaParadaCamilla}',
          enabled: enabled,
        ),
        const SizedBox(height: 8),
        const Text(
          'Al calcular una ruta, nadie se recoge más pronto que el adelanto máximo respecto a ir directo a su '
          'cita, y se descarta el orden que haga llegar a alguien más tarde que el margen.',
          style: TextStyle(fontSize: 11.5, height: 1.35, color: AppColors.gray500),
        ),
      ],
    );
  }
}
