import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/disponibilidad/disponibilidad_celda.dart';
import 'package:material_ui/material_ui.dart';

/// Fila genérica de la matriz: nombre | 7 celdas | total
class MatrizFila extends StatelessWidget {
  const MatrizFila({
    required this.nombre,
    required this.celdas,
    required this.total,
    this.fondo,
    this.alto = 44,
    super.key,
  });

  final Widget nombre;
  final List<Widget> celdas;
  final Widget total;
  final Color? fondo;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: alto,
      decoration: BoxDecoration(
        color: fondo,
        border: const Border(bottom: BorderSide(color: AppColors.gray100)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: kMatrizColNombre,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium),
              child: Align(alignment: Alignment.centerLeft, child: nombre),
            ),
          ),
          for (final Widget c in celdas) Expanded(child: c),
          SizedBox(width: kMatrizColTotal, child: total),
        ],
      ),
    );
  }
}

/// Grupo de una franja: fila resumen + una fila por dotación (si está desplegado)
class MatrizGrupo extends StatelessWidget {
  const MatrizGrupo({
    required this.franja,
    required this.dotaciones,
    required this.dias,
    required this.plegada,
    required this.onToggle,
    required this.esSeleccion,
    required this.onSeleccionar,
    super.key,
  });

  final TipoTurno franja;
  final List<DotacionEntity> dotaciones;
  final List<CoberturaDia> dias;
  final bool plegada;
  final VoidCallback onToggle;
  final bool Function(DateTime fecha, String? dotacionId) esSeleccion;
  final void Function(DateTime fecha, String? dotacionId) onSeleccionar;

  CoberturaCelda _semana(CoberturaCelda Function(CoberturaDia) f) =>
      dias.fold(CoberturaCelda.vacia, (CoberturaCelda a, CoberturaDia d) => a + f(d));

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        MatrizFila(
          fondo: AppColors.primarySurface,
          nombre: MatrizGrupoNombre(
            franja: franja,
            plegada: plegada,
            numDotaciones: dotaciones.length,
            onTap: onToggle,
          ),
          celdas: <Widget>[
            for (final CoberturaDia d in dias)
              DisponibilidadCelda(
                celda: d.franja(franja),
                diaPlanificado: d.planificado,
                destacada: true,
                onTap: () => onSeleccionar(d.fecha, null),
              ),
          ],
          total: DisponibilidadTotalCelda(celda: _semana((CoberturaDia d) => d.franja(franja))),
        ),
        if (!plegada)
          for (final DotacionEntity dot in dotaciones)
            MatrizFila(
              nombre: MatrizDotacionNombre(dotacion: dot),
              celdas: <Widget>[
                for (final CoberturaDia d in dias)
                  DisponibilidadCelda(
                    celda: d.dotacion(dot.id),
                    diaPlanificado: d.planificado,
                    seleccionada: esSeleccion(d.fecha, dot.id),
                    onTap: () => onSeleccionar(d.fecha, dot.id),
                  ),
              ],
              total: DisponibilidadTotalCelda(celda: _semana((CoberturaDia d) => d.dotacion(dot.id))),
            ),
      ],
    );
  }
}

/// Nombre de un grupo de franja con botón de plegar
class MatrizGrupoNombre extends StatelessWidget {
  const MatrizGrupoNombre({
    required this.franja,
    required this.plegada,
    required this.numDotaciones,
    required this.onTap,
    super.key,
  });

  final TipoTurno franja;
  final bool plegada;
  final int numDotaciones;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(plegada ? Icons.chevron_right : Icons.expand_more, size: 18, color: AppColors.primary),
          const SizedBox(width: 4),
          Icon(CoberturaEstilos.iconoFranja(franja), size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            franja == TipoTurno.personalizado ? 'Otras franjas' : franja.nombre,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 6),
          Text('($numDotaciones)', style: const TextStyle(fontSize: 12, color: AppColors.gray500)),
        ],
      ),
    );
  }
}

/// Nombre de una dotación dentro de su grupo
class MatrizDotacionNombre extends StatelessWidget {
  const MatrizDotacionNombre({required this.dotacion, super.key});

  final DotacionEntity dotacion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 26),
      child: Tooltip(
        message: '${dotacion.nombre}\n${dotacion.cantidadUnidades} puestos/día',
        child: Text(
          dotacion.nombre,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: AppColors.gray800),
        ),
      ),
    );
  }
}

/// Turnos que no cuentan para ninguna dotación (por día)
class MatrizFilaSinDotacion extends StatelessWidget {
  const MatrizFilaSinDotacion({required this.dias, super.key});

  final List<CoberturaDia> dias;

  @override
  Widget build(BuildContext context) {
    final int total = dias.fold(0, (int a, CoberturaDia d) => a + d.turnosSinDotacion.length);
    return MatrizFila(
      fondo: AppColors.warning.withValues(alpha: 0.06),
      nombre: const Tooltip(
        message: 'Turnos sin dotación asignada y sin una dotación compatible única.\n'
            'Asígnales una dotación para que cuenten en la cobertura.',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.link_off, size: 16, color: AppColors.warning),
            SizedBox(width: 6),
            Text(
              'Sin dotación',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.badgeMantenimientoText),
            ),
          ],
        ),
      ),
      celdas: <Widget>[
        for (final CoberturaDia d in dias)
          Center(
            child: Text(
              d.turnosSinDotacion.isEmpty ? '—' : '${d.turnosSinDotacion.length}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: d.turnosSinDotacion.isEmpty ? AppColors.gray300 : AppColors.badgeMantenimientoText,
              ),
            ),
          ),
      ],
      total: Center(
        child: Text(
          '$total turnos',
          style: const TextStyle(fontSize: 12, color: AppColors.badgeMantenimientoText),
        ),
      ),
    );
  }
}
