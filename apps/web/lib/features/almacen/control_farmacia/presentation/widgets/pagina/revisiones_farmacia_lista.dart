import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/control_farmacia_cubit.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/widgets/control_farmacia_comunes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Historial de revisiones de farmacia (la más reciente arriba)
class RevisionesFarmaciaLista extends StatelessWidget {
  const RevisionesFarmaciaLista({super.key});

  @override
  Widget build(BuildContext context) {
    final ControlFarmaciaState s = context.watch<ControlFarmaciaCubit>().state;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outline),
      ),
      child: ListView.separated(
        itemCount: s.revisiones.length,
        separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.gray100),
        itemBuilder: (BuildContext context, int i) =>
            _RevisionTile(revision: s.revisiones[i], seleccionada: s.revisiones[i].id == s.seleccionadaId),
      ),
    );
  }
}

class _RevisionTile extends StatelessWidget {
  const _RevisionTile({required this.revision, required this.seleccionada});

  final RevisionFarmaciaEntity revision;
  final bool seleccionada;

  @override
  Widget build(BuildContext context) {
    final RevisionFarmaciaEntity r = revision;
    return Material(
      color: seleccionada ? AppColors.primarySoft : Colors.transparent,
      child: InkWell(
        onTap: () => context.read<ControlFarmaciaCubit>().seleccionar(r.id),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      DateFormat('dd/MM/yyyy · HH:mm').format(r.createdAt),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gray900),
                    ),
                  ),
                  FarmaciaEtiqueta(
                    texto: r.origen.etiqueta,
                    color: r.origen == OrigenRevisionFarmacia.importacion ? AppColors.info : AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                r.revisadoPorNombre,
                style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray600),
              ),
              const SizedBox(height: 6),
              Text(
                '${r.nLineas} productos · ${r.nAjustes} ajustes · ${r.nFaltas} a cero',
                style: TextStyle(
                  fontSize: AppSizes.fontSmall,
                  color: r.nFaltas > 0 ? AppColors.error : AppColors.gray600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
