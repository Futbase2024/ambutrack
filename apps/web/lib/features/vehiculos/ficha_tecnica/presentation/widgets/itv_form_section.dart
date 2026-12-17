import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/widgets/form/vehiculo_form_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Sección "ITV" del formulario de vehículo: matriculación, última y próxima
/// ITV, con la próxima calculada según la antigüedad de la ambulancia
class ItvFormSection extends StatelessWidget {
  const ItvFormSection({required this.data, required this.onChanged, super.key});

  final VehiculoFormData data;
  final VoidCallback onChanged;

  void _set(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'ITV'),
        GestionFormColumns(
          children: <Widget>[
            Column(
              children: <Widget>[
                GestionFormRow(
                  label: '1ª matriculación',
                  child: GestionDateField(
                    value: data.ficha.fechaPrimeraMatriculacion,
                    onChanged: (DateTime? v) => _set(() => data.ficha.fechaPrimeraMatriculacion = v),
                  ),
                ),
                GestionFormRow(
                  label: 'Nº tarjeta ITV',
                  child: GestionTextField(controller: data.ficha.tarjeta, hint: 'Nº de serie de la tarjeta'),
                ),
              ],
            ),
            Column(
              children: <Widget>[
                GestionFormRow(
                  label: 'Última ITV',
                  child: GestionDateField(
                    value: data.ficha.ultimaItv,
                    onChanged: (DateTime? v) => _set(() => data.ficha.ultimaItv = v),
                  ),
                ),
                GestionFormRow(
                  label: 'Próxima ITV',
                  child: GestionDateField(
                    // La clave cambia al aplicar el cálculo para refrescar el campo
                    key: ValueKey<DateTime?>(data.fechaProximaItv),
                    value: data.fechaProximaItv,
                    onChanged: (DateTime? v) => _set(() => data.fechaProximaItv = v),
                  ),
                ),
              ],
            ),
          ],
        ),
        _ProximaItvCalculada(data: data, onAplicar: (DateTime f) => _set(() => data.fechaProximaItv = f)),
      ],
    );
  }
}

/// Aviso con la próxima ITV que corresponde por antigüedad, si no coincide
/// con la que hay puesta
class _ProximaItvCalculada extends StatelessWidget {
  const _ProximaItvCalculada({required this.data, required this.onAplicar});

  final VehiculoFormData data;
  final ValueChanged<DateTime> onAplicar;

  static final DateFormat _fmt = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context) {
    final DateTime? calculada = data.ficha.proximaItvCalculada;
    final DateTime? actual = data.fechaProximaItv;
    if (calculada == null || (actual != null && DateUtils.isSameDay(actual, calculada))) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.event_repeat, size: 16, color: AppColors.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Por antigüedad le toca la ITV el ${_fmt.format(calculada)} '
              '(ambulancias: anual hasta 5 años, semestral después).',
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
            ),
          ),
          TextButton(onPressed: () => onAplicar(calculada), child: const Text('Usar esta fecha')),
        ],
      ),
    );
  }
}
