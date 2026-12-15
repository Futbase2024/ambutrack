import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/tipos_ausencia_dias_cubit.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/tipos_dias/tipo_ausencia_dias_form_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el listado de tipos de ausencia con sus días al año por convenio
Future<void> mostrarTiposAusenciaDias(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<TiposAusenciaDiasCubit>(
      create: (BuildContext _) => TiposAusenciaDiasCubit(getIt<TipoAusenciaRepository>())..cargar(),
      child: const TiposAusenciaDiasDialog(),
    ),
  );
}

/// Días al año (convenio) por motivo: valor por defecto de la empresa.
/// Cada trabajador puede tener un ajuste propio por año en su ficha.
class TiposAusenciaDiasDialog extends StatefulWidget {
  const TiposAusenciaDiasDialog({super.key});

  @override
  State<TiposAusenciaDiasDialog> createState() => _TiposAusenciaDiasDialogState();
}

class _TiposAusenciaDiasDialogState extends State<TiposAusenciaDiasDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GestionFormDialog(
        title: 'Días por convenio',
        subtitle: 'Valor por defecto de la empresa',
        icon: Icons.event_note_outlined,
        size: GestionFormSize.small,
        formKey: _formKey,
        readOnly: true,
        onSave: () => Navigator.of(context).pop(),
        children: <Widget>[
          BlocBuilder<TiposAusenciaDiasCubit, TiposAusenciaDiasState>(
            builder: (BuildContext context, TiposAusenciaDiasState state) {
              if (state.cargando) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: AppLoadingIndicator()),
                );
              }
              if (state.tipos.isEmpty) {
                return _Mensaje(state.error ?? 'No hay tipos de ausencia activos.');
              }
              return _Tabla(tipos: state.tipos);
            },
          ),
          const _Mensaje(
            'Vacío = sin límite (bajas, formación...). Cómputo: laborables (lunes a viernes '
            'sin festivos) o naturales (días seguidos), según el convenio de cada motivo. '
            'En la ficha de cada trabajador, pestaña "Días anuales", se puede ajustar por año.',
          ),
        ],
      ),
    );
  }
}

class _Tabla extends StatelessWidget {
  const _Tabla({required this.tipos});

  final List<TipoAusenciaEntity> tipos;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const _Fila(
          motivo: 'Motivo',
          aprobacion: 'Aprobación',
          computo: 'Cómputo',
          dias: 'Días al año',
          cabecera: true,
        ),
        for (final TipoAusenciaEntity t in tipos)
          _Fila(
            motivo: t.nombre,
            aprobacion: t.requiereAprobacion ? 'Sí' : 'No',
            computo: t.computoDias.esNaturales ? 'Naturales' : 'Laborables',
            dias: t.diasAnuales == null ? 'Sin límite' : '${t.diasAnuales}',
            onEditar: () => mostrarTipoAusenciaDiasForm(context, tipo: t),
          ),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.motivo,
    required this.aprobacion,
    required this.computo,
    required this.dias,
    this.cabecera = false,
    this.onEditar,
  });

  final String motivo;
  final String aprobacion;
  final String computo;
  final String dias;
  final bool cabecera;
  final VoidCallback? onEditar;

  @override
  Widget build(BuildContext context) {
    final TextStyle estilo = cabecera
        ? const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.gray500)
        : const TextStyle(fontSize: 12.5, color: AppColors.gray800);
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: cabecera ? AppColors.gray50 : null,
        border: const Border(bottom: BorderSide(color: AppColors.gray100)),
      ),
      padding: const EdgeInsets.only(left: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Text(motivo, style: estilo.copyWith(fontWeight: FontWeight.w600)),
          ),
          Expanded(flex: 2, child: Text(aprobacion, style: estilo)),
          Expanded(flex: 2, child: Text(computo, style: estilo)),
          Expanded(
            flex: 2,
            child: Text(dias, textAlign: TextAlign.end, style: estilo),
          ),
          SizedBox(
            width: 44,
            child: onEditar == null
                ? null
                : IconButton(
                    onPressed: onEditar,
                    tooltip: 'Editar días',
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    color: AppColors.secondaryLight,
                    visualDensity: VisualDensity.compact,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(texto, style: const TextStyle(fontSize: 11.5, color: AppColors.gray500, height: 1.4)),
    );
  }
}
