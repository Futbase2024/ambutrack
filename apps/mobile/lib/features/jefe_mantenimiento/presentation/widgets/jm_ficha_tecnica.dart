import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import 'jm_abrir_documento.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');
final NumberFormat _n = NumberFormat.decimalPattern('es');

bool _tiene(String? v) => v != null && v.trim().isNotEmpty;

/// Identificación, capacidad y homologación del vehículo
class JmIdentificacionSeccion extends StatelessWidget {
  const JmIdentificacionSeccion({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final VehiculoEntity v = vehiculo;
    final DateTime? adquisicion = v.fechaAdquisicion;
    final String silla = <String>[
      if (v.tieneSillaElectrica) 'Silla eléctrica',
      if (v.tieneSoporteSillaElectrica) 'Soporte de silla',
    ].join(' · ');
    return JefaturaBloqueTarjeta(
      titulo: 'Identificación',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          JefaturaDato(etiqueta: 'Matrícula', valor: v.matricula),
          if (_tiene(v.numeroInterno)) JefaturaDato(etiqueta: 'Nº interno', valor: v.numeroInterno!),
          if (_tiene(v.alias)) JefaturaDato(etiqueta: 'Alias', valor: v.alias!),
          if (_tiene(v.clasificacion)) JefaturaDato(etiqueta: 'Clasificación', valor: v.clasificacion!),
          if (_tiene(v.categoria)) JefaturaDato(etiqueta: 'Categoría', valor: v.categoria),
          if (v.anioFabricacion > 0) JefaturaDato(etiqueta: 'Año', valor: '${v.anioFabricacion}'),
          if (_tiene(v.numeroBastidor)) JefaturaDato(etiqueta: 'Nº de bastidor', valor: v.numeroBastidor),
          if (adquisicion != null) JefaturaDato(etiqueta: 'Adquisición', valor: _fecha.format(adquisicion.toLocal())),
          if (_tiene(v.homologacionSanitaria)) JefaturaDato(etiqueta: 'Homologación', valor: v.homologacionSanitaria),
          if (v.capacidadPasajeros != null) JefaturaDato(etiqueta: 'Plazas', valor: '${v.capacidadPasajeros}'),
          if (v.capacidadCamilla != null) JefaturaDato(etiqueta: 'Camillas', valor: '${v.capacidadCamilla}'),
          if (v.numeroCarros != null) JefaturaDato(etiqueta: 'Carros', valor: '${v.numeroCarros}'),
          if (silla.isNotEmpty) JefaturaDato(etiqueta: 'Silla', valor: silla),
          if (_tiene(v.observaciones)) JefaturaDato(etiqueta: 'Observaciones', valor: v.observaciones!),
        ],
      ),
    );
  }
}

/// Datos de la tarjeta ITV (ficha técnica) y enlace a su documento
class JmFichaTecnicaSeccion extends StatelessWidget {
  const JmFichaTecnicaSeccion({super.key, required this.ficha});

  final FichaTecnicaVehiculo? ficha;

  @override
  Widget build(BuildContext context) {
    final FichaTecnicaVehiculo? f = ficha;
    final String? url = f?.fichaTecnicaUrl;
    return JefaturaBloqueTarjeta(
      titulo: 'Ficha técnica',
      accion: _tiene(url) ? JmBotonVerDocumento(url: url!, texto: 'Tarjeta ITV') : null,
      child: f == null || f.vacia ? const JefaturaVacio('Sin datos de la tarjeta ITV.') : _DatosFicha(ficha: f),
    );
  }
}

class _DatosFicha extends StatelessWidget {
  const _DatosFicha({required this.ficha});

  final FichaTecnicaVehiculo ficha;

  @override
  Widget build(BuildContext context) {
    final FichaTecnicaVehiculo f = ficha;
    final List<int> medidas = <int?>[f.longitudMm, f.anchuraMm, f.alturaMm].whereType<int>().toList();
    final DateTime? matriculacion = f.fechaPrimeraMatriculacion;
    final DateTime? ultimaItv = f.ultimaItv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_tiene(f.version)) JefaturaDato(etiqueta: 'Versión', valor: f.version!),
        if (_tiene(f.color)) JefaturaDato(etiqueta: 'Color', valor: f.color!),
        if (f.potenciaCv != null) JefaturaDato(etiqueta: 'Potencia', valor: '${f.potenciaCv} CV (${f.potenciaKw} kW)'),
        if (f.cilindrada != null) JefaturaDato(etiqueta: 'Cilindrada', valor: '${_n.format(f.cilindrada)} cm³'),
        if (_tiene(f.tipoCombustible)) JefaturaDato(etiqueta: 'Combustible', valor: f.tipoCombustible!),
        if (_tiene(f.nivelEmisiones)) JefaturaDato(etiqueta: 'Emisiones', valor: f.nivelEmisiones!),
        if (_tiene(f.medidaNeumaticos)) JefaturaDato(etiqueta: 'Neumáticos', valor: f.medidaNeumaticos!),
        if (f.mmaKg != null) JefaturaDato(etiqueta: 'MMA', valor: '${_n.format(f.mmaKg)} kg'),
        if (medidas.length == 3)
          JefaturaDato(etiqueta: 'Medidas (L×A×H)', valor: '${medidas.map(_n.format).join(' × ')} mm'),
        if (_tiene(f.contrasenaHomologacion))
          JefaturaDato(etiqueta: 'Contraseña homol.', valor: f.contrasenaHomologacion!),
        if (_tiene(f.tarjetaItv)) JefaturaDato(etiqueta: 'Nº tarjeta ITV', valor: f.tarjetaItv!),
        if (matriculacion != null)
          JefaturaDato(etiqueta: '1ª matriculación', valor: _fecha.format(matriculacion.toLocal())),
        if (ultimaItv != null) JefaturaDato(etiqueta: 'Última ITV', valor: _fecha.format(ultimaItv.toLocal())),
      ],
    );
  }
}
