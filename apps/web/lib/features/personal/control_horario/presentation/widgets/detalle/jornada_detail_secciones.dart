import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_chips.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/detalle/jornada_detail_panel.dart';
import 'package:material_ui/material_ui.dart';

const TextStyle _gris = TextStyle(fontSize: 12, color: AppColors.gray500);

/// Incidencias con botones Justificar / Descartar
class JornadaIncidenciasLista extends StatelessWidget {
  const JornadaIncidenciasLista({required this.jornada, required this.acciones, super.key});

  final JornadaDia jornada;
  final JornadaAcciones acciones;

  @override
  Widget build(BuildContext context) {
    if (jornada.incidencias.isEmpty) {
      return const Text('Sin incidencias', style: _gris);
    }
    return Column(
      children: <Widget>[
        for (final IncidenciaJornada i in jornada.incidencias)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      JornadaBadge(texto: i.texto, color: JornadaFormato.colorIncidencia(i)),
                      if (i.resolucion != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('${i.resolucion!.accion.etiqueta}: ${i.resolucion!.motivo}', style: _gris),
                        ),
                    ],
                  ),
                ),
                if (!i.resuelta) ...<Widget>[
                  _Boton(
                    texto: 'Justificar',
                    color: AppColors.success,
                    onTap: () => acciones.onResolver(jornada, i, AccionControlHorario.justificada),
                  ),
                  _Boton(
                    texto: 'Descartar',
                    color: AppColors.gray600,
                    onTap: () => acciones.onResolver(jornada, i, AccionControlHorario.descartada),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Fichajes del día (con anulación) y botones para añadir entrada/salida
class JornadaFichajesLista extends StatelessWidget {
  const JornadaFichajesLista({required this.jornada, required this.acciones, super.key});

  final JornadaDia jornada;
  final JornadaAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final List<RegistroHorarioEntity> fichajes = <RegistroHorarioEntity>[
      for (final TramoFichaje t in jornada.tramos) ...<RegistroHorarioEntity>[?t.entrada, ?t.salida],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (fichajes.isEmpty) const Text('Sin fichajes', style: _gris),
        for (final RegistroHorarioEntity f in fichajes) _FichajeFila(jornada: jornada, fichaje: f, acciones: acciones),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: () => acciones.onAnadir(jornada, 'entrada'),
              icon: const Icon(Icons.login, size: 16),
              label: const Text('Añadir entrada'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.success),
            ),
            OutlinedButton.icon(
              onPressed: () => acciones.onAnadir(jornada, 'salida'),
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('Añadir salida'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
            ),
          ],
        ),
      ],
    );
  }
}

class _FichajeFila extends StatelessWidget {
  const _FichajeFila({required this.jornada, required this.fichaje, required this.acciones});

  final JornadaDia jornada;
  final RegistroHorarioEntity fichaje;
  final JornadaAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final bool entrada = fichaje.tipo.toLowerCase() == 'entrada';
    final List<String> info = <String>[
      if ((fichaje.ubicacion ?? '').isNotEmpty) fichaje.ubicacion!,
      if ((fichaje.vehiculoMatricula ?? '').isNotEmpty) fichaje.vehiculoMatricula!,
      if (fichaje.precisionGps != null) '±${fichaje.precisionGps!.round()} m',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Icon(entrada ? Icons.login : Icons.logout, size: 16, color: entrada ? AppColors.success : AppColors.error),
          const SizedBox(width: 6),
          Text(
            '${entrada ? 'Entrada' : 'Salida'} ${JornadaFormato.hora(fichaje.fechaHora.toLocal())}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          if (fichaje.esManual) ...<Widget>[
            const SizedBox(width: 6),
            const JornadaBadge(texto: 'Manual', color: AppColors.info),
          ],
          const SizedBox(width: 6),
          Expanded(
            child: Text(info.join(' · '), overflow: TextOverflow.ellipsis, style: _gris),
          ),
          IconButton(
            tooltip: 'Anular fichaje',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.block, size: 16, color: AppColors.error),
            onPressed: () => acciones.onAnular(jornada, fichaje),
          ),
        ],
      ),
    );
  }
}

/// Historial de correcciones y resoluciones (inmutable)
class JornadaAuditoria extends StatelessWidget {
  const JornadaAuditoria({required this.acciones, super.key});

  final List<ControlHorarioAccionEntity> acciones;

  @override
  Widget build(BuildContext context) {
    if (acciones.isEmpty) {
      return const Center(child: Text('Sin correcciones ni revisiones', style: _gris));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: acciones.length,
      separatorBuilder: (BuildContext _, int _) => const Divider(height: 16),
      itemBuilder: (BuildContext context, int i) {
        final ControlHorarioAccionEntity a = acciones[acciones.length - 1 - i];
        final DateTime? cuando = a.createdAt?.toLocal();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(a.accion.etiqueta, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            Text(a.motivo, style: const TextStyle(fontSize: 13, color: AppColors.gray800)),
            Text(
              '${(a.usuarioNombre ?? 'Usuario').toUpperCase()} · '
              '${cuando == null ? '' : '${JornadaFormato.fecha(cuando)} ${JornadaFormato.hora(cuando)}'}',
              style: _gris,
            ),
          ],
        );
      },
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({required this.texto, required this.color, required this.onTap});

  final String texto;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Text(texto),
    );
  }
}
