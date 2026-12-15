import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Semanas destino (las 8 siguientes) con atajos: siguiente, próximas 4, hasta fin de mes
class CopiarSemanaDestinos extends FormField<Set<DateTime>> {
  CopiarSemanaDestinos({
    required DateTime lunesOrigen,
    required Set<DateTime> seleccionadas,
    required ValueChanged<Set<DateTime>> onChanged,
    super.key,
  }) : super(
         initialValue: seleccionadas,
         validator: (_) => seleccionadas.isEmpty ? 'Elige al menos una semana' : null,
         builder: (FormFieldState<Set<DateTime>> state) => _DestinosBody(
           state: state,
           lunesOrigen: lunesOrigen,
           seleccionadas: seleccionadas,
           onChanged: onChanged,
         ),
       );

  /// Lunes de las 8 semanas siguientes a [lunesOrigen]
  static List<DateTime> semanasDisponibles(DateTime lunesOrigen) => <DateTime>[
    for (int i = 1; i <= 8; i++) DateTime(lunesOrigen.year, lunesOrigen.month, lunesOrigen.day + 7 * i),
  ];
}

class _DestinosBody extends StatelessWidget {
  const _DestinosBody({
    required this.state,
    required this.lunesOrigen,
    required this.seleccionadas,
    required this.onChanged,
  });

  final FormFieldState<Set<DateTime>> state;
  final DateTime lunesOrigen;
  final Set<DateTime> seleccionadas;
  final ValueChanged<Set<DateTime>> onChanged;

  static final DateFormat _f = DateFormat('d MMM', 'es_ES');

  void _fijar(Iterable<DateTime> semanas) {
    final Set<DateTime> nuevas = Set<DateTime>.of(semanas);
    state.didChange(nuevas);
    onChanged(nuevas);
  }

  void _alternar(DateTime lunes, bool marcar) {
    final Set<DateTime> nuevas = Set<DateTime>.of(seleccionadas);
    if (marcar) {
      nuevas.add(lunes);
    } else {
      nuevas.remove(lunes);
    }
    _fijar(nuevas);
  }

  @override
  Widget build(BuildContext context) {
    final List<DateTime> semanas = CopiarSemanaDestinos.semanasDisponibles(lunesOrigen);
    // Semanas que empiezan dentro del mes de la semana origen
    final List<DateTime> delMes = semanas.where((DateTime l) => l.month == lunesOrigen.month).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            _Atajo(texto: 'Siguiente', onTap: () => _fijar(semanas.take(1))),
            _Atajo(texto: 'Próximas 4', onTap: () => _fijar(semanas.take(4))),
            if (delMes.isNotEmpty) _Atajo(texto: 'Hasta fin de mes', onTap: () => _fijar(delMes)),
            _Atajo(texto: 'Ninguna', onTap: () => _fijar(const <DateTime>[])),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: state.hasError ? AppColors.error : AppColors.gray300),
          ),
          child: Column(
            children: <Widget>[
              for (final DateTime l in semanas)
                GestionCheckField(
                  value: seleccionadas.contains(l),
                  text: '${_f.format(l)} – ${_f.format(DateTime(l.year, l.month, l.day + 6))}',
                  onChanged: (bool v) => _alternar(l, v),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 2),
          child: Text(
            state.errorText ?? '${seleccionadas.length} semana(s) seleccionada(s)',
            style: TextStyle(fontSize: 11, color: state.hasError ? AppColors.error : AppColors.gray500),
          ),
        ),
      ],
    );
  }
}

class _Atajo extends StatelessWidget {
  const _Atajo({required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gray300),
        ),
        child: Text(texto, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.gray600)),
      ),
    );
  }
}
