import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_manual_barra.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/sugerencias_ruta_dialog.dart';
import 'package:flutter/material.dart';

/// Esquina inferior derecha del mapa: ruta en construcción o botones para empezar una
/// (a mano, sugerida) y mostrar las rutas ya guardadas.
class PanelRutaMapa extends StatelessWidget {
  const PanelRutaMapa({
    required this.ruta,
    required this.traslados,
    required this.nombre,
    required this.punto,
    required this.soloMarcados,
    required this.verGuardadas,
    required this.onCambio,
    required this.onCalcular,
    required this.onVerGuardadas,
    super.key,
  });

  final SeleccionRutaManual ruta;
  final List<TrasladoEntity> traslados;
  final String Function(TrasladoEntity t) nombre;
  final PuntoTraslado punto;
  final bool soloMarcados;
  final bool verGuardadas;

  /// Cambia la selección y redibuja el mapa
  final void Function(VoidCallback cambio) onCambio;
  final VoidCallback onCalcular;
  final VoidCallback onVerGuardadas;

  Future<void> _sugerir(BuildContext context) async {
    final List<SugerenciaRuta> sugerencias = const SugeridorRutas().sugerir(traslados, punto);
    if (sugerencias.isEmpty) {
      await showResultDialog(
        context: context,
        title: 'Sin sugerencias',
        message: 'No hay traslados sin asignar con destino (u origen) y hora parecidos para juntar.\n\n'
            'Solo se tienen en cuenta los que ya están ubicados en el mapa.',
        type: ResultType.info,
      );
      return;
    }
    final List<String>? ids = await SugerenciasRutaDialog.mostrar(context, sugerencias: sugerencias, nombre: nombre);
    if (ids != null) {
      onCambio(() => ruta.empezarCon(ids));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ruta.activa) {
      return BarraRutaManual(
        elegidos: ruta.elegidos(traslados),
        nombre: nombre,
        onQuitar: (TrasladoEntity t) => onCambio(() => ruta.alternar(t.id)),
        onCalcular: onCalcular,
        onCancelar: () => onCambio(ruta.salir),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _BotonSecundario(
          icono: verGuardadas ? Icons.visibility_off_outlined : Icons.timeline,
          texto: verGuardadas ? 'Ocultar rutas' : 'Rutas guardadas',
          onPressed: onVerGuardadas,
        ),
        const SizedBox(width: 8),
        _BotonSecundario(icono: Icons.auto_awesome_outlined, texto: 'Sugerir rutas', onPressed: () => _sugerir(context)),
        const SizedBox(width: 8),
        BotonCrearRuta(onPressed: () => onCambio(() => ruta.empezar(soloMarcados ? traslados : null))),
      ],
    );
  }
}

class _BotonSecundario extends StatelessWidget {
  const _BotonSecundario({required this.icono, required this.texto, required this.onPressed});

  final IconData icono;
  final String texto;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 18),
      label: Text(texto),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
