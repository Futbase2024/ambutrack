import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/recorrido_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/reproduccion_recorrido.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Paradas del recorrido en orden: hora prevista, recoger/dejar y paciente.
/// La alcanzada en la reproducción se resalta; pulsar una salta a ella.
class ListaParadasRecorrido extends StatelessWidget {
  const ListaParadasRecorrido({
    required this.repro,
    required this.color,
    required this.nombre,
    required this.lugar,
    required this.onParada,
    required this.onDetalle,
    super.key,
  });

  final ReproduccionRecorrido repro;
  final Color color;
  final String Function(TrasladoEntity t) nombre;

  /// Dirección del extremo (origen al recoger, destino al dejar)
  final String Function(TrasladoEntity t, {required bool origen}) lugar;
  final ValueChanged<int> onParada;
  final ValueChanged<TrasladoEntity> onDetalle;

  @override
  Widget build(BuildContext context) {
    final List<ParadaRecorrido> paradas = repro.recorrido.paradas;
    final List<DateTime> llegadas = repro.llegadas;
    final int actual = repro.paradaActual;
    return ListView.builder(
      shrinkWrap: true,
      itemCount: paradas.length,
      itemBuilder: (BuildContext context, int i) => _FilaParada(
        numero: i + 1,
        parada: paradas[i],
        prevista: i < llegadas.length ? llegadas[i] : null,
        nombre: nombre(paradas[i].traslado),
        lugar: lugar(paradas[i].traslado, origen: paradas[i].recoger),
        color: color,
        estado: i < actual ? _Estado.hecha : (i == actual ? _Estado.actual : _Estado.pendiente),
        onTap: () {
          repro.irAParada(i);
          onParada(i);
        },
        onDetalle: () => onDetalle(paradas[i].traslado),
      ),
    );
  }
}

enum _Estado { hecha, actual, pendiente }

class _FilaParada extends StatelessWidget {
  const _FilaParada({
    required this.numero,
    required this.parada,
    required this.prevista,
    required this.nombre,
    required this.lugar,
    required this.color,
    required this.estado,
    required this.onTap,
    required this.onDetalle,
  });

  final int numero;
  final ParadaRecorrido parada;

  /// Llegada prevista en lo planificado
  final DateTime? prevista;
  final String nombre;
  final String lugar;
  final Color color;
  final _Estado estado;
  final VoidCallback onTap;
  final VoidCallback onDetalle;

  @override
  Widget build(BuildContext context) {
    final bool actual = estado == _Estado.actual;
    final String hora = prevista == null ? '--:--' : DateFormat('HH:mm').format(prevista!);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: actual ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Opacity(
          opacity: estado == _Estado.hecha ? 0.55 : 1,
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 11,
                backgroundColor: parada.recoger ? color : Colors.white,
                child: Text(
                  '$numero',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: parada.recoger ? Colors.white : color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(hora, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray800)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${parada.recoger ? 'Recoger' : 'Dejar'} · $nombre',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: actual ? FontWeight.w800 : FontWeight.w600),
                    ),
                    if (lugar.trim().isNotEmpty)
                      Text(
                        lugar,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ver traslado',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.open_in_new, size: 16, color: AppColors.gray600),
                onPressed: onDetalle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
