import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:material_ui/material_ui.dart';

/// Acciones permitidas sobre cada inspección del historial
class ItsHistorialAcciones {
  const ItsHistorialAcciones({
    required this.onVerCertificado,
    this.onEditar,
    this.onEliminar,
  });

  final ValueChanged<VehiculoItsEntity> onVerCertificado;

  /// null si el usuario no puede editar
  final ValueChanged<VehiculoItsEntity>? onEditar;

  /// null si el usuario no es administrador
  final ValueChanged<VehiculoItsEntity>? onEliminar;
}

/// Lista de inspecciones de un vehículo (la más reciente primero)
class ItsHistorialLista extends StatelessWidget {
  const ItsHistorialLista({required this.items, required this.acciones, super.key});

  final List<VehiculoItsEntity> items;
  final ItsHistorialAcciones acciones;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Este vehículo no tiene ninguna ITS registrada',
            style: TextStyle(fontSize: 13, color: AppColors.gray500),
          ),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: items.length,
      separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.gray200),
      itemBuilder: (BuildContext _, int i) =>
          _ItsHistorialFila(its: items[i], actual: i == 0, acciones: acciones),
    );
  }
}

class _ItsHistorialFila extends StatelessWidget {
  const _ItsHistorialFila({required this.its, required this.actual, required this.acciones});

  final VehiculoItsEntity its;
  final bool actual;
  final ItsHistorialAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final int pendientes = its.deficienciasPendientes;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _ItsHistorialCabecera(its: its, actual: actual),
                const SizedBox(height: 4),
                Text(
                  '${its.entidadCertificadora} · Nº ${GestionFormatters.texto(its.numeroCertificado)} · '
                  'Vence ${GestionFormatters.fecha(its.fechaVencimiento)}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
                ),
                if (its.deficiencias.isNotEmpty)
                  Text(
                    '${its.deficiencias.length} deficiencias · $pendientes pendientes de subsanar',
                    style: TextStyle(fontSize: 12, color: pendientes > 0 ? AppColors.warning : AppColors.gray500),
                  ),
                if (its.observaciones != null)
                  Text(its.observaciones!, style: const TextStyle(fontSize: 12, color: AppColors.gray500)),
              ],
            ),
          ),
          _ItsHistorialBotones(its: its, acciones: acciones),
        ],
      ),
    );
  }
}

class _ItsHistorialCabecera extends StatelessWidget {
  const _ItsHistorialCabecera({required this.its, required this.actual});

  final VehiculoItsEntity its;
  final bool actual;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          GestionFormatters.fecha(its.fechaInspeccion),
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.gray900),
        ),
        const SizedBox(width: 10),
        ItsBadge(texto: its.resultado.etiqueta, color: ItsPresentacion.colorResultado(its.resultado)),
        if (actual) ...<Widget>[
          const SizedBox(width: 6),
          const ItsBadge(texto: 'Última', color: AppColors.primary),
        ],
      ],
    );
  }
}

class _ItsHistorialBotones extends StatelessWidget {
  const _ItsHistorialBotones({required this.its, required this.acciones});

  final VehiculoItsEntity its;
  final ItsHistorialAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<VehiculoItsEntity>? editar = acciones.onEditar;
    final ValueChanged<VehiculoItsEntity>? eliminar = acciones.onEliminar;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          tooltip: its.documentoPath == null ? 'Sin certificado adjunto' : 'Ver certificado',
          onPressed: its.documentoPath == null ? null : () => acciones.onVerCertificado(its),
          icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.info),
        ),
        if (editar != null)
          IconButton(
            tooltip: 'Editar',
            onPressed: () => editar(its),
            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.secondaryLight),
          ),
        if (eliminar != null)
          IconButton(
            tooltip: 'Eliminar',
            onPressed: () => eliminar(its),
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
          ),
      ],
    );
  }
}
