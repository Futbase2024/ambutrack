import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import 'taller_campos.dart';

/// Hoja para elegir a quién se asigna una orden o avería. Devuelve el elegido o null
Future<MecanicoTallerEntity?> elegirMecanicoTaller(
  BuildContext context, {
  required Future<List<MecanicoTallerEntity>> Function() cargar,
  String? actualId,
}) {
  return showModalBottomSheet<MecanicoTallerEntity>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _SelectorMecanico(cargar: cargar, actualId: actualId),
  );
}

class _SelectorMecanico extends StatefulWidget {
  const _SelectorMecanico({required this.cargar, required this.actualId});

  final Future<List<MecanicoTallerEntity>> Function() cargar;
  final String? actualId;

  @override
  State<_SelectorMecanico> createState() => _SelectorMecanicoState();
}

class _SelectorMecanicoState extends State<_SelectorMecanico> {
  late final Future<List<MecanicoTallerEntity>> _futuro = widget.cargar();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const TallerCabeceraSheet(titulo: 'Asignar a'),
              Flexible(
                child: FutureBuilder<List<MecanicoTallerEntity>>(
                  future: _futuro,
                  builder: (BuildContext context, AsyncSnapshot<List<MecanicoTallerEntity>> s) {
                    if (s.hasError) {
                      return const _Mensaje('No se han podido cargar los mecánicos.');
                    }
                    final List<MecanicoTallerEntity>? lista = s.data;
                    if (lista == null) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                      );
                    }
                    if (lista.isEmpty) {
                      return const _Mensaje('No hay mecánicos dados de alta en la empresa.');
                    }
                    return _Lista(lista: lista, actualId: widget.actualId);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.lista, required this.actualId});

  final List<MecanicoTallerEntity> lista;
  final String? actualId;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      children: <Widget>[
        for (final MecanicoTallerEntity m in lista)
          ListTile(
            contentPadding: const EdgeInsets.only(right: 12),
            leading: Icon(
              m.esMecanico ? Icons.engineering_outlined : Icons.manage_accounts_outlined,
              color: AppColors.primary,
            ),
            title: Text(m.nombre, style: JefaturaTexto.labelLg),
            subtitle: Text(m.esMecanico ? 'Mecánico' : 'Jefe de mantenimiento', style: JefaturaTexto.labelSm),
            trailing: m.id == actualId ? const Icon(Icons.check_rounded, color: AppColors.success) : null,
            onTap: () => Navigator.of(context).pop(m),
          ),
      ],
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 12, 16),
      child: Text(texto, style: JefaturaTexto.labelMd),
    );
  }
}
