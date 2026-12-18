import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:flutter/material.dart';

/// Lista de grupos de traslados que podrían ir juntos; al elegir uno devuelve sus ids
class SugerenciasRutaDialog extends StatelessWidget {
  const SugerenciasRutaDialog({required this.sugerencias, required this.nombre, super.key});

  final List<SugerenciaRuta> sugerencias;
  final String Function(TrasladoEntity t) nombre;

  static Future<List<String>?> mostrar(
    BuildContext context, {
    required List<SugerenciaRuta> sugerencias,
    required String Function(TrasladoEntity t) nombre,
  }) {
    return showDialog<List<String>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SugerenciasRutaDialog(sugerencias: sugerencias, nombre: nombre),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const _Cabecera(),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: sugerencias.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int i) => _TarjetaSugerencia(
                      sugerencia: sugerencias[i],
                      nombre: nombre,
                      onElegir: () => Navigator.of(context).pop(sugerencias[i].ids),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Icon(Icons.auto_awesome_outlined, color: AppColors.primary),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Rutas sugeridas',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              SizedBox(height: 2),
              Text(
                'Traslados sin asignar con el mismo destino (u origen), horas parecidas y '
                'domicilios en la misma dirección. Si quedan a ambos lados del destino, '
                'mejor en vehículos distintos. Elige uno para calcular su ruta.',
                style: TextStyle(fontSize: 12.5, color: AppColors.gray600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TarjetaSugerencia extends StatelessWidget {
  const _TarjetaSugerencia({required this.sugerencia, required this.nombre, required this.onElegir});

  final SugerenciaRuta sugerencia;
  final String Function(TrasladoEntity t) nombre;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity primero = sugerencia.traslados.first;
    final bool porDestino = sugerencia.comun == ComunRuta.destino;
    final String lugar = ((porDestino ? primero.destino : primero.origen) ?? '').trim();
    return InkWell(
      onTap: onElegir,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.gray200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${sugerencia.traslados.length} traslados · ${porDestino ? 'van a' : 'salen de'} '
              '${lugar.isEmpty ? 'el mismo sitio' : lugar}',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
            const SizedBox(height: 6),
            for (final TrasladoEntity t in sugerencia.traslados)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${horaTrasladoMapa(t)}  ${nombre(t)}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
