import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

/// Cabecera fija del nuevo checklist: atrás + matrícula, tipo, kilometraje y progreso
class NuevoChecklistCabecera extends StatelessWidget {
  const NuevoChecklistCabecera({
    super.key,
    required this.onVolver,
    required this.matricula,
    required this.tipo,
    required this.onTipo,
    required this.kmController,
    required this.kmAnterior,
    required this.revisados,
    required this.total,
  });

  final VoidCallback onVolver;
  final String? matricula;
  final TipoChecklist tipo;
  final ValueChanged<TipoChecklist>? onTipo;
  final TextEditingController kmController;
  final double? kmAnterior;
  final int revisados;
  final int total;

  @override
  Widget build(BuildContext context) {
    final String? mat = matricula;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    onPressed: onVolver,
                    icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                    tooltip: 'Volver a Checklists',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Nuevo checklist',
                      style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
                    ),
                  ),
                  if (mat != null) _ChipMatricula(mat),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: 8),
                    _TipoChips(tipo: tipo, onTipo: onTipo),
                    const SizedBox(height: 12),
                    _CampoKm(controller: kmController, kmAnterior: kmAnterior),
                    const SizedBox(height: 12),
                    _Progreso(revisados: revisados, total: total),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipMatricula extends StatelessWidget {
  const _ChipMatricula(this.matricula);

  final String matricula;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(999)),
      child: Text(
        matricula,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.primary,
          fontFeatures: _tabulares,
        ),
      ),
    );
  }
}

/// Pre-servicio / Post-servicio / Mensual
class _TipoChips extends StatelessWidget {
  const _TipoChips({required this.tipo, required this.onTipo});

  final TipoChecklist tipo;
  final ValueChanged<TipoChecklist>? onTipo;

  static const List<(TipoChecklist, String)> _opciones = <(TipoChecklist, String)>[
    (TipoChecklist.preServicio, 'Pre-servicio'),
    (TipoChecklist.postServicio, 'Post-servicio'),
    (TipoChecklist.mensual, 'Mensual'),
  ];

  @override
  Widget build(BuildContext context) {
    final ValueChanged<TipoChecklist>? cambiar = onTipo;
    return Row(
      children: <Widget>[
        for (final (TipoChecklist t, String etiqueta) in _opciones) ...<Widget>[
          if (t != _opciones.first.$1) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: t == tipo,
              child: Material(
                color: t == tipo ? AppColors.primary : AppColors.surface,
                shape: StadiumBorder(side: BorderSide(color: t == tipo ? AppColors.primary : AppColors.outline)),
                child: InkWell(
                  onTap: cambiar == null || t == tipo ? null : () => cambiar(t),
                  customBorder: const StadiumBorder(),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    alignment: Alignment.center,
                    child: Text(
                      etiqueta,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: t == tipo ? Colors.white : AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CampoKm extends StatelessWidget {
  const _CampoKm({required this.controller, required this.kmAnterior});

  final TextEditingController controller;
  final double? kmAnterior;

  @override
  Widget build(BuildContext context) {
    final double? anterior = kmAnterior;
    OutlineInputBorder borde(Color color, {double width = 1}) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );
    return Row(
      children: <Widget>[
        const Expanded(
          child: Text(
            'Kilometraje',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.onSurface),
          ),
        ),
        SizedBox(
          width: 160,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.right,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontFeatures: _tabulares),
            decoration: InputDecoration(
              isDense: true,
              hintText: anterior != null && anterior > 0 ? '${anterior.round()}' : 'km',
              hintStyle: const TextStyle(color: AppColors.onSurfaceMuted, fontFeatures: _tabulares),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: borde(AppColors.outline),
              enabledBorder: borde(AppColors.outline),
              focusedBorder: borde(AppColors.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _Progreso extends StatelessWidget {
  const _Progreso({required this.revisados, required this.total});

  final int revisados;
  final int total;

  @override
  Widget build(BuildContext context) {
    final double valor = total > 0 ? revisados / total : 0;
    final Color color = total > 0 && revisados == total ? AppColors.success : AppColors.primary;
    const TextStyle base = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFeatures: _tabulares);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('$revisados de $total revisados', style: base.copyWith(color: AppColors.onSurfaceMuted)),
            ),
            Text('${(valor * 100).round()}%', style: base.copyWith(color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: valor,
            minHeight: 8,
            backgroundColor: AppColors.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
