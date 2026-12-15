import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/presencia_badge.dart';
import 'package:material_ui/material_ui.dart';

/// Cabecera: conductor, contacto, vehículo, turno y presencia
class JornadaCabecera extends StatelessWidget {
  const JornadaCabecera({
    required this.recurso,
    required this.ahora,
    required this.contacto,
    required this.onCerrar,
    super.key,
  });

  final RecursoTurno recurso;
  final DateTime ahora;
  final ContactoConductor? contacto;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
      decoration: const BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Avatar(nombre: recurso.nombreConductor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  recurso.nombreConductor,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                const SizedBox(height: 4),
                _LineaContacto(contacto: contacto),
                const SizedBox(height: 6),
                _LineaVehiculo(recurso: recurso),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (recurso.fichajesCargados) PresenciaBadge(presencia: recurso.presencia(ahora)),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: onCerrar,
                    icon: const Icon(Icons.close, color: AppColors.gray600),
                  ),
                ],
              ),
              if (recurso.vehiculoCambiado) VehiculoCambiadoAviso(matriculaReal: recurso.fichaje?.matriculaReal),
            ],
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.nombre});

  final String nombre;

  String get _iniciales {
    final List<String> partes = nombre.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    return partes.take(2).map((String p) => p[0]).join();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppColors.primary,
      child: Text(
        _iniciales,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
      ),
    );
  }
}

class _LineaContacto extends StatelessWidget {
  const _LineaContacto({required this.contacto});

  final ContactoConductor? contacto;

  @override
  Widget build(BuildContext context) {
    final ContactoConductor? c = contacto;
    final List<String> partes = <String>[
      if (c != null && JornadaFormat.categoria(c.categoria).isNotEmpty) JornadaFormat.categoria(c.categoria),
      if (c?.dni?.isNotEmpty ?? false) 'DNI ${c!.dni}',
      if (c?.telefonoPreferente?.isNotEmpty ?? false) '📞 ${c!.telefonoPreferente}',
      if (c?.email?.isNotEmpty ?? false) c!.email!,
    ];
    return Text(
      partes.isEmpty ? 'Sin datos de contacto' : partes.join('  ·  '),
      style: const TextStyle(fontSize: 12.5, color: AppColors.gray600),
    );
  }
}

class _LineaVehiculo extends StatelessWidget {
  const _LineaVehiculo({required this.recurso});

  final RecursoTurno recurso;

  @override
  Widget build(BuildContext context) {
    final int? camilla = recurso.capacidadCamilla;
    final bool? silla = recurso.tieneSillaElectrica;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        JornadaBadge(texto: recurso.matricula, color: AppColors.primary, icono: Icons.local_shipping_outlined),
        if (camilla != null)
          JornadaBadge(
            texto: camilla > 0 ? 'Con camilla' : 'Sin camilla',
            color: camilla > 0 ? AppColors.secondary : AppColors.gray500,
            icono: Icons.airline_seat_flat,
          ),
        if (silla != null)
          JornadaBadge(
            texto: silla ? 'Con silla eléctrica' : 'Sin silla eléctrica',
            color: silla ? AppColors.secondary : AppColors.gray500,
            icono: Icons.accessible,
          ),
        JornadaBadge(
          texto: 'Turno ${JornadaFormat.hhmm(recurso.inicio)} – ${JornadaFormat.hhmm(recurso.fin)}',
          color: AppColors.gray700,
          icono: Icons.schedule,
        ),
      ],
    );
  }
}
