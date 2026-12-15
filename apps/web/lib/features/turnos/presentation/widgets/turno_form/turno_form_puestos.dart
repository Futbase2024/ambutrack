part of '../turno_form_dialog.dart';

/// Puesto del turno: solo para funciones sin vehículo (jefe de tráfico,
/// administración...). Puede cambiar de un día a otro; por defecto el de la ficha.
mixin _TurnoFormPuestos on State<TurnoFormDialog> {
  String? _idPuesto;
  List<PuestoEntity> _puestosDisponibles = <PuestoEntity>[];
  bool _isLoadingPuestos = false;

  Future<void> _loadPuestos() async {
    setState(() => _isLoadingPuestos = true);
    try {
      final List<PuestoEntity> puestos = List<PuestoEntity>.of(await TablasMaestrasService().getPuestos())
        ..sort((PuestoEntity a, PuestoEntity b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
      if (!mounted) {
        return;
      }
      setState(() {
        _puestosDisponibles = puestos;
        _isLoadingPuestos = false;
        if (_idPuesto != null && !puestos.any((PuestoEntity p) => p.id == _idPuesto)) {
          debugPrint('⚠️ Puesto no encontrado, limpiando: $_idPuesto');
          _idPuesto = null;
        }
      });
    } catch (e) {
      debugPrint('❌ Error al cargar puestos: $e');
      if (mounted) {
        setState(() => _isLoadingPuestos = false);
      }
    }
  }

  String? _nombrePuesto(String? id) =>
      _puestosDisponibles.where((PuestoEntity p) => p.id == id).firstOrNull?.nombre;
}
