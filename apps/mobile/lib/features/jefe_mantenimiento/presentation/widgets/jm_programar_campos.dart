import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';

InputDecoration _decoracion(String etiqueta) => InputDecoration(
  labelText: etiqueta,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
);

/// Selector de vehículo
class JmCampoVehiculo extends StatelessWidget {
  const JmCampoVehiculo({super.key, required this.vehiculos, required this.valor, required this.onChanged});

  final List<VehiculoEntity> vehiculos;
  final VehiculoEntity? valor;
  final ValueChanged<VehiculoEntity?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<VehiculoEntity>(
      initialValue: valor,
      isExpanded: true,
      decoration: _decoracion('Vehículo'),
      items: <DropdownMenuItem<VehiculoEntity>>[
        for (final VehiculoEntity v in vehiculos)
          DropdownMenuItem<VehiculoEntity>(value: v, child: Text(etiquetaVehiculo(v))),
      ],
      onChanged: onChanged,
    );
  }
}

/// Selector del tipo de intervención
class JmCampoTipoCita extends StatelessWidget {
  const JmCampoTipoCita({super.key, required this.valor, required this.onChanged});

  final TipoCitaMantenimiento valor;
  final ValueChanged<TipoCitaMantenimiento>? onChanged;

  static String _texto(TipoCitaMantenimiento t) => switch (t) {
    TipoCitaMantenimiento.revision => 'Revisión por kilómetros',
    TipoCitaMantenimiento.itv => 'ITV periódica',
    TipoCitaMantenimiento.reparacion => 'Reparación en taller',
  };

  @override
  Widget build(BuildContext context) {
    final ValueChanged<TipoCitaMantenimiento>? cambiar = onChanged;
    return DropdownButtonFormField<TipoCitaMantenimiento>(
      initialValue: valor,
      isExpanded: true,
      decoration: _decoracion('Tipo de intervención'),
      items: <DropdownMenuItem<TipoCitaMantenimiento>>[
        for (final TipoCitaMantenimiento t in TipoCitaMantenimiento.values)
          DropdownMenuItem<TipoCitaMantenimiento>(value: t, child: Text(_texto(t))),
      ],
      onChanged: cambiar == null ? null : (TipoCitaMantenimiento? t) => t == null ? null : cambiar(t),
    );
  }
}

/// Selector opcional del taller o estación
class JmCampoTaller extends StatelessWidget {
  const JmCampoTaller({super.key, required this.talleres, required this.valor, required this.onChanged});

  final List<TallerEntity> talleres;
  final TallerEntity? valor;
  final ValueChanged<TallerEntity?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<TallerEntity?>(
      initialValue: valor,
      isExpanded: true,
      decoration: _decoracion('Taller / estación (opcional)'),
      items: <DropdownMenuItem<TallerEntity?>>[
        const DropdownMenuItem<TallerEntity?>(child: Text('Sin especificar')),
        for (final TallerEntity t in talleres) DropdownMenuItem<TallerEntity?>(value: t, child: Text(t.nombre)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Fecha + hora de inicio y fin de la franja en que el vehículo no estará disponible
class JmCampoFranja extends StatelessWidget {
  const JmCampoFranja({
    super.key,
    required this.dia,
    required this.desde,
    required this.hasta,
    required this.valida,
    required this.onDia,
    required this.onDesde,
    required this.onHasta,
  });

  final DateTime dia;
  final TimeOfDay desde;
  final TimeOfDay hasta;
  final bool valida;
  final ValueChanged<DateTime>? onDia;
  final ValueChanged<TimeOfDay>? onDesde;
  final ValueChanged<TimeOfDay>? onHasta;

  Future<void> _elegirDia(BuildContext context) async {
    final DateTime hoy = DateTime.now();
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: dia,
      firstDate: DateTime(hoy.year, hoy.month, hoy.day),
      lastDate: DateTime(hoy.year + 2),
      locale: const Locale('es'),
    );
    if (d != null) {
      onDia?.call(d);
    }
  }

  Future<void> _elegirHora(BuildContext context, TimeOfDay inicial, ValueChanged<TimeOfDay>? onHora) async {
    final TimeOfDay? t = await showTimePicker(context: context, initialTime: inicial);
    if (t != null) {
      onHora?.call(t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool activo = onDia != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Selector(
          etiqueta: 'Fecha',
          valor: DateFormat('EEE d MMM yyyy', 'es').format(dia),
          icono: Icons.event_outlined,
          onTap: activo ? () => _elegirDia(context) : null,
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _Selector(
                etiqueta: 'No disponible desde',
                valor: desde.format(context),
                icono: Icons.schedule_outlined,
                onTap: activo ? () => _elegirHora(context, desde, onDesde) : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Selector(
                etiqueta: 'Hasta',
                valor: hasta.format(context),
                icono: Icons.schedule_outlined,
                onTap: activo ? () => _elegirHora(context, hasta, onHasta) : null,
              ),
            ),
          ],
        ),
        if (!valida) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            'La hora de fin debe ser posterior a la de inicio.',
            style: AppTextStyles.caption.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _Selector extends StatelessWidget {
  const _Selector({required this.etiqueta, required this.valor, required this.icono, required this.onTap});

  final String etiqueta;
  final String valor;
  final IconData icono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _decoracion(etiqueta).copyWith(suffixIcon: Icon(icono, size: 20)),
        child: Text(valor, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
      ),
    );
  }
}
