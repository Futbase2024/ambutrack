import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:material_ui/material_ui.dart';

/// Atajos de periodo: resto del mes del turno o hasta fin del mes siguiente
class RepetirTurnoPresets extends StatelessWidget {
  const RepetirTurnoPresets({required this.origen, required this.opciones, required this.onElegir, super.key});

  final TurnoEntity origen;
  final OpcionesRepeticion opciones;
  final void Function(DateTime desde, DateTime hasta) onElegir;

  @override
  Widget build(BuildContext context) {
    final OpcionesRepeticion mes = OpcionesRepeticion.porDefecto(origen, DateTime.now());
    final DateTime finSiguiente = DateTime(mes.hasta.year, mes.hasta.month + 2, 0);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        _Chip(
          texto: 'Resto del mes',
          seleccionado: opciones.desde == mes.desde && opciones.hasta == mes.hasta,
          onTap: () => onElegir(mes.desde, mes.hasta),
        ),
        _Chip(
          texto: 'Hasta fin del mes siguiente',
          seleccionado: opciones.desde == mes.desde && opciones.hasta == finSiguiente,
          onTap: () => onElegir(mes.desde, finSiguiente),
        ),
      ],
    );
  }
}

/// Selector de días de la semana (L M X J V S D) con atajos Lun–Vie / Todos
class RepetirTurnoDiasSemana extends StatelessWidget {
  const RepetirTurnoDiasSemana({required this.seleccionados, required this.onChanged, super.key});

  final Set<int> seleccionados;
  final ValueChanged<Set<int>> onChanged;

  static const List<String> _letras = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  static const Set<int> _todos = <int>{1, 2, 3, 4, 5, 6, 7};

  void _alternar(int dia) {
    final Set<int> nuevos = Set<int>.of(seleccionados);
    if (!nuevos.remove(dia)) {
      nuevos.add(dia);
    }
    onChanged(nuevos);
  }

  bool _igual(Set<int> otros) => seleccionados.length == otros.length && seleccionados.containsAll(otros);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int d = 1; d <= 7; d++) ...<Widget>[
              if (d > 1) const SizedBox(width: 4),
              _DiaChip(
                letra: _letras[d - 1],
                seleccionado: seleccionados.contains(d),
                finDeSemana: d >= DateTime.saturday,
                onTap: () => _alternar(d),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          children: <Widget>[
            _Chip(
              texto: 'Lun–Vie',
              seleccionado: _igual(OpcionesRepeticion.laborables),
              onTap: () => onChanged(OpcionesRepeticion.laborables),
            ),
            _Chip(texto: 'Todos', seleccionado: _igual(_todos), onTap: () => onChanged(_todos)),
          ],
        ),
      ],
    );
  }
}

class _DiaChip extends StatelessWidget {
  const _DiaChip({required this.letra, required this.seleccionado, required this.finDeSemana, required this.onTap});

  final String letra;
  final bool seleccionado;
  final bool finDeSemana;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = finDeSemana ? AppColors.turnoGuardia : AppColors.primary;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: seleccionado ? color : Colors.white,
          border: Border.all(color: seleccionado ? color : AppColors.gray300),
        ),
        child: Text(
          letra,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: seleccionado ? Colors.white : AppColors.gray600,
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.texto, required this.seleccionado, required this.onTap});

  final String texto;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: seleccionado ? AppColors.primarySurface : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: seleccionado ? AppColors.primary : AppColors.gray300),
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 12,
            fontWeight: seleccionado ? FontWeight.w600 : FontWeight.w500,
            color: seleccionado ? AppColors.primary : AppColors.gray600,
          ),
        ),
      ),
    );
  }
}
