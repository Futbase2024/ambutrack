import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Lee "lat, lng" de un texto: coordenadas sueltas o un enlace de Google Maps
/// (`.../@36.27,-6.08,17z`). Admite coma o espacio como separador. Null si no son válidas.
LatLng? leerCoordenadas(String texto) {
  final RegExpMatch? m = RegExp(r'(-?\d{1,3}\.\d+)\s*[,;\s]\s*(-?\d{1,3}\.\d+)').firstMatch(texto);
  if (m == null) {
    return null;
  }
  final double? lat = double.tryParse(m.group(1)!);
  final double? lng = double.tryParse(m.group(2)!);
  if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
    return null;
  }
  return LatLng(lat, lng);
}

/// Buscador de dirección libre + campo de coordenadas del mapa a pantalla completa
class UbicacionBuscadorBarra extends StatefulWidget {
  const UbicacionBuscadorBarra({
    required this.consultaInicial,
    required this.onBuscar,
    required this.onCoordenadas,
    super.key,
  });

  final String consultaInicial;
  final ValueChanged<String> onBuscar;
  final ValueChanged<LatLng> onCoordenadas;

  @override
  State<UbicacionBuscadorBarra> createState() => _UbicacionBuscadorBarraState();
}

class _UbicacionBuscadorBarraState extends State<UbicacionBuscadorBarra> {
  late final TextEditingController _direccion = TextEditingController(text: widget.consultaInicial);
  final TextEditingController _coords = TextEditingController();
  String? _errorCoords;

  @override
  void dispose() {
    _direccion.dispose();
    _coords.dispose();
    super.dispose();
  }

  void _irCoordenadas() {
    final LatLng? p = leerCoordenadas(_coords.text);
    setState(() => _errorCoords = p == null ? 'Formato: 36.2712, -6.0891' : null);
    if (p != null) {
      widget.onCoordenadas(p);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 3,
            child: _Campo(
              controller: _direccion,
              hint: 'Calle, número, localidad…',
              icono: Icons.travel_explore,
              boton: 'Buscar',
              onEnviar: () => widget.onBuscar(_direccion.text),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: _Campo(
              controller: _coords,
              hint: 'Coordenadas o enlace de Google Maps',
              icono: Icons.my_location,
              boton: 'Ir',
              error: _errorCoords,
              onEnviar: _irCoordenadas,
            ),
          ),
        ],
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({
    required this.controller,
    required this.hint,
    required this.icono,
    required this.boton,
    required this.onEnviar,
    this.error,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icono;
  final String boton;
  final VoidCallback onEnviar;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onEnviar(),
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              errorText: error,
              prefixIcon: Icon(icono, size: 18, color: AppColors.gray500),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: onEnviar, child: Text(boton)),
      ],
    );
  }
}
