import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/orden_reparacion_repository.dart';
import 'package:flutter/material.dart';

/// Opciones del selector de mecánico (los jefes de mantenimiento se marcan)
List<GestionOption<String>> opcionesMecanicos(List<MecanicoTallerEntity> mecanicos) => mecanicos
    .map((MecanicoTallerEntity m) => GestionOption<String>(m.id, m.esMecanico ? m.nombre : '${m.nombre} (JEFE)'))
    .toList(growable: false);

/// Pide el mecánico al que asignar un trabajo. Devuelve null si se cancela.
Future<MecanicoTallerEntity?> showAsignarMecanicoDialog(
  BuildContext context, {
  required String titulo,
  String? subtitulo,
  String? actualId,
}) {
  return showDialog<MecanicoTallerEntity>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _AsignarMecanicoDialog(titulo: titulo, subtitulo: subtitulo, actualId: actualId),
  );
}

class _AsignarMecanicoDialog extends StatefulWidget {
  const _AsignarMecanicoDialog({required this.titulo, this.subtitulo, this.actualId});

  final String titulo;
  final String? subtitulo;
  final String? actualId;

  @override
  State<_AsignarMecanicoDialog> createState() => _AsignarMecanicoDialogState();
}

class _AsignarMecanicoDialogState extends State<_AsignarMecanicoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<MecanicoTallerEntity>? _mecanicos;
  String? _error;
  String? _seleccionId;

  @override
  void initState() {
    super.initState();
    _seleccionId = widget.actualId;
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    try {
      final List<MecanicoTallerEntity> lista = await getIt<OrdenReparacionRepository>().getMecanicos();
      if (mounted) {
        setState(() => _mecanicos = lista);
      }
    } catch (e) {
      debugPrint('❌ AsignarMecanicoDialog: Error cargando mecánicos: $e');
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _guardar() {
    final List<MecanicoTallerEntity> lista = _mecanicos ?? const <MecanicoTallerEntity>[];
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(lista.where((MecanicoTallerEntity m) => m.id == _seleccionId).firstOrNull);
  }

  @override
  Widget build(BuildContext context) {
    final List<MecanicoTallerEntity>? lista = _mecanicos;
    return SafeArea(
      child: GestionFormDialog(
        title: widget.titulo,
        subtitle: widget.subtitulo,
        icon: Icons.engineering_outlined,
        size: GestionFormSize.small,
        formKey: _formKey,
        isEditing: true,
        saveLabel: 'Asignar',
        onSave: _guardar,
        children: <Widget>[
          if (_error != null)
            GestionFormSection(title: 'No se pudieron cargar los mecánicos: $_error', first: true)
          else if (lista == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: AppLoadingIndicator(message: 'Cargando mecánicos...'),
            )
          else ...<Widget>[
            const GestionFormSection(title: 'Recibirá un aviso en la app', first: true),
            GestionFormRow(
              label: 'Mecánico',
              required: true,
              child: GestionSearchField<String>(
                value: _seleccionId,
                required: true,
                hint: lista.isEmpty ? 'No hay mecánicos activos' : 'Buscar mecánico',
                options: opcionesMecanicos(lista),
                onChanged: (String? v) => setState(() => _seleccionId = v),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
