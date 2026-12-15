import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_fases.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:material_ui/material_ui.dart';

/// Lista de traslados de la jornada, con hora programada frente a la real
class JornadaTrasladosLista extends StatelessWidget {
  const JornadaTrasladosLista({
    required this.resumen,
    required this.analisis,
    required this.valores,
    required this.onDetalle,
    required this.onDesasignar,
    super.key,
  });

  final JornadaConductorResumen resumen;
  final PlanificacionAnalisis analisis;
  final PlanificarTrasladoValores valores;
  final ValueChanged<TrasladoEntity> onDetalle;
  final ValueChanged<TrasladoEntity> onDesasignar;

  @override
  Widget build(BuildContext context) {
    final List<TrasladoEntity> lista = <TrasladoEntity>[...resumen.traslados, ...resumen.cancelados];
    if (lista.isEmpty) {
      return const _SinTraslados();
    }
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: lista.length,
      separatorBuilder: (BuildContext context, int i) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int i) => _TrasladoTarjeta(
        traslado: lista[i],
        orden: i < resumen.traslados.length ? i + 1 : null,
        valores: valores,
        conflictos: analisis.conflictos[lista[i].id] ?? const <String>[],
        onDetalle: () => onDetalle(lista[i]),
        onDesasignar: GrupoPlanificacion.of(lista[i]) == GrupoPlanificacion.asignados
            ? () => onDesasignar(lista[i])
            : null,
      ),
    );
  }
}

class _SinTraslados extends StatelessWidget {
  const _SinTraslados();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.event_available_outlined, size: 40, color: AppColors.gray300),
          SizedBox(height: 8),
          Text('Sin traslados asignados este día', style: TextStyle(fontSize: 13, color: AppColors.gray500)),
        ],
      ),
    );
  }
}

class _TrasladoTarjeta extends StatelessWidget {
  const _TrasladoTarjeta({
    required this.traslado,
    required this.orden,
    required this.valores,
    required this.conflictos,
    required this.onDetalle,
    required this.onDesasignar,
  });

  final TrasladoEntity traslado;

  /// Posición en la ruta (null = cancelado)
  final int? orden;
  final PlanificarTrasladoValores valores;
  final List<String> conflictos;
  final VoidCallback onDetalle;
  final VoidCallback? onDesasignar;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final bool cancelado = orden == null;
    final String terapia = valores.terapia(t);
    return Opacity(
      opacity: cancelado ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: conflictos.isNotEmpty ? AppColors.error : AppColors.gray200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _Encabezado(
              traslado: t,
              orden: orden,
              tipo: valores.tipo(t),
              onDetalle: onDetalle,
              onDesasignar: onDesasignar,
            ),
            const SizedBox(height: 6),
            Text(
              valores.paciente(t).isEmpty ? 'Paciente sin datos' : valores.paciente(t),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
            const SizedBox(height: 2),
            Text(
              '${_lugar(valores.origen(t), valores.localidadOrigen(t))}  →  '
              '${_lugar(valores.destino(t), valores.localidadDestino(t))}',
              style: const TextStyle(fontSize: 12, color: AppColors.gray700),
            ),
            if (terapia.isNotEmpty || _horasReales(t).isNotEmpty) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                <String>[terapia, _horasReales(t)].where((String s) => s.isNotEmpty).join(' · '),
                style: const TextStyle(fontSize: 11.5, color: AppColors.gray500),
              ),
            ],
            for (final String c in conflictos)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: JornadaBadge(texto: c, color: AppColors.error, icono: Icons.warning_amber_rounded),
              ),
          ],
        ),
      ),
    );
  }

  static String _lugar(String nombre, String localidad) => localidad.isEmpty ? nombre : '$nombre ($localidad)';

  /// "Recogida 08:52 (7 min tarde) · Fin 09:40"
  static String _horasReales(TrasladoEntity t) {
    final List<String> partes = <String>[];
    if (t.fechaEnOrigen != null) {
      final String desfase = JornadaFases.textoDesfase(t);
      partes.add('Recogida ${JornadaFormat.hhmm(t.fechaEnOrigen)}${desfase.isEmpty ? '' : ' ($desfase)'}');
    }
    if (t.fechaFinalizado != null) {
      partes.add('Fin ${JornadaFormat.hhmm(t.fechaFinalizado)}');
    }
    return partes.join(' · ');
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.traslado,
    required this.orden,
    required this.tipo,
    required this.onDetalle,
    required this.onDesasignar,
  });

  final TrasladoEntity traslado;
  final int? orden;
  final String tipo;
  final VoidCallback onDetalle;
  final VoidCallback? onDesasignar;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final Color color = JornadaFormat.colorEstado(t.estado);
    return Row(
      children: <Widget>[
        if (orden != null)
          CircleAvatar(
            radius: 10,
            backgroundColor: AppColors.primary,
            child: Text(
              '$orden',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
        const SizedBox(width: 8),
        Text(
          JornadaFormat.hhmm(t.horaProgramada),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.gray900),
        ),
        const SizedBox(width: 10),
        JornadaBadge(texto: JornadaFormat.estado(t.estado), color: color, icono: JornadaFormat.iconoEstado(t.estado)),
        const Spacer(),
        if (tipo.isNotEmpty) JornadaBadge(texto: tipo, color: tipo == 'IDA' ? AppColors.primary : AppColors.secondary),
        if (t.requiereCamilla ?? false) ...<Widget>[
          const SizedBox(width: 6),
          const Tooltip(
            message: 'Requiere camilla',
            child: Icon(Icons.airline_seat_flat, size: 16, color: AppColors.gray600),
          ),
        ],
        if (t.requiereSillaRuedas ?? false) ...<Widget>[
          const SizedBox(width: 6),
          const Tooltip(
            message: 'Requiere silla de ruedas',
            child: Icon(Icons.accessible, size: 16, color: AppColors.gray600),
          ),
        ],
        const SizedBox(width: 4),
        _Acciones(onDetalle: onDetalle, onDesasignar: onDesasignar),
      ],
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({required this.onDetalle, required this.onDesasignar});

  final VoidCallback onDetalle;
  final VoidCallback? onDesasignar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          tooltip: 'Ver detalle',
          visualDensity: VisualDensity.compact,
          onPressed: onDetalle,
          icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.info),
        ),
        if (onDesasignar != null)
          IconButton(
            tooltip: 'Desasignar',
            visualDensity: VisualDensity.compact,
            onPressed: onDesasignar,
            icon: const Icon(Icons.person_remove_outlined, size: 18, color: AppColors.warning),
          ),
      ],
    );
  }
}
