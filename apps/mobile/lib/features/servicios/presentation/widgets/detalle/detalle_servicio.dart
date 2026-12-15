import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../traslado_formato.dart';
import 'detalle_seccion.dart';

/// Sección SERVICIO: motivo, ida/vuelta, recurrencia, ambulancia, prioridad,
/// código y última actualización de estado
class DetalleServicio extends StatelessWidget {
  const DetalleServicio({super.key, required this.traslado, this.tipoAmbulancia});

  final TrasladoEntity traslado;

  /// Nombre del tipo de ambulancia (resuelto aparte desde `tipos_vehiculo`)
  final String? tipoAmbulancia;

  static const Map<String, String> _recurrencias = <String, String>{
    'unico': 'Servicio único',
    'diario': 'Diario',
    'semanal': 'Semanal',
    'semanas_alternas': 'Semanas alternas',
    'dias_alternos': 'Días alternos',
    'mensual': 'Mensual',
    'especifico': 'Fechas específicas',
  };

  static bool _tiene(String? v) => v != null && v.trim().isNotEmpty;

  /// "Ida · vuelta a las 13:25" / "Vuelta" / "Ida (sin vuelta)"
  static String? _trayecto(TrasladoEntity t) {
    final String? tipo = t.tipoTraslado;
    if (tipo == null) return null;
    if (tipo == 'vuelta') return 'Vuelta';
    final TrasladoDatosServicioEntity? s = t.datosServicio;
    if (s == null || s.requiereVuelta == null) return 'Ida';
    if (!s.requiereVuelta!) return 'Ida (sin vuelta)';
    return _tiene(s.horaVuelta) ? 'Ida · vuelta a las ${s.horaVuelta}' : 'Ida · con vuelta';
  }

  static String _prioridad(int p) {
    if (p <= 3) return 'Alta ($p)';
    if (p <= 6) return 'Normal ($p)';
    return 'Baja ($p)';
  }

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final String? motivo = t.motivoTraslado?.nombre;
    final String? trayecto = _trayecto(t);
    final String? recurrencia = _recurrencias[t.datosServicio?.tipoRecurrencia];
    final List<Widget> datos = <Widget>[
      if (_tiene(motivo)) DetalleDato(icon: Icons.local_hospital_outlined, label: 'Motivo', value: motivo!.toUpperCase()),
      if (trayecto != null) DetalleDato(icon: Icons.swap_horiz, label: 'Trayecto', value: trayecto),
      if (recurrencia != null) DetalleDato(icon: Icons.event_repeat, label: 'Periodicidad', value: recurrencia),
      if (_tiene(tipoAmbulancia))
        DetalleDato(icon: Icons.medical_services_outlined, label: 'Tipo de ambulancia', value: tipoAmbulancia!),
      if (_tiene(t.matriculaVehiculo))
        DetalleDato(icon: Icons.directions_car, label: 'Vehículo', value: t.matriculaVehiculo!),
      DetalleDato(icon: Icons.flag_outlined, label: 'Prioridad', value: _prioridad(t.prioridad)),
      if (_tiene(t.codigo)) DetalleDato(icon: Icons.tag, label: 'Código', value: t.codigo!),
      if (t.ultimaActualizacionEstado != null)
        DetalleDato(
          icon: Icons.update,
          label: 'Última actualización',
          value: TrasladoFormato.fechaHora(t.ultimaActualizacionEstado!),
        ),
    ];

    return DetalleSeccion(
      icon: Icons.local_shipping_outlined,
      titulo: 'Servicio',
      child: Column(
        children: <Widget>[
          for (int i = 0; i < datos.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSizes.spacingMedium),
            datos[i],
          ],
        ],
      ),
    );
  }
}
