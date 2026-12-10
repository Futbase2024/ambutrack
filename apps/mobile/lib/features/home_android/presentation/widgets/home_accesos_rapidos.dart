import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../registro_horario/presentation/utils/turno_activo.dart';
import '../models/home_datos_turno.dart';

/// Acceso rápido de la cuadrícula de Inicio
class _Acceso {
  const _Acceso(
    this.imagen,
    this.fondo,
    this.titulo,
    this.subtitulo,
    this.ruta, {
    this.requiereTurno = true,
    this.colorTitulo = AppColors.onSurface,
  });

  /// Ilustración en `lib/assets/images/acceso_*.png` (256 px)
  final String imagen;
  final Color fondo;
  final String titulo;
  final String subtitulo;
  final String ruta;
  final bool requiereTurno;
  final Color colorTitulo;
}

/// Cuadrícula 2×3 con los accesos más usados: ilustración grande centrada
///
/// "Fichar" cambia según el turno: sin turno → "Iniciar turno"; con turno →
/// "Finalizar turno" con la hora de entrada. Fichar y Partes diarios siempre
/// están disponibles; el resto necesita el turno iniciado (ilustración en
/// gris + candado y, al pulsarlos, se explica por qué).
class HomeAccesosRapidos extends StatelessWidget {
  const HomeAccesosRapidos({super.key, required this.turno});

  final HomeDatosTurno turno;

  static const String _ruta = 'lib/assets/images';

  static final List<_Acceso> _resto = <_Acceso>[
    const _Acceso('$_ruta/acceso_checklist.png', AppColors.secondarySoft, 'Checklist', 'Revisión del vehículo',
        '/checklist-ambulancia'),
    _Acceso('$_ruta/acceso_caducidades.png', AppColors.warning.withValues(alpha: 0.12), 'Caducidades',
        'Material del vehículo', '/vehiculo/caducidades'),
    _Acceso('$_ruta/acceso_equipamiento.png', AppColors.info.withValues(alpha: 0.12), 'Equipamiento',
        'Inventario a bordo', '/vehiculo/equipamiento'),
    const _Acceso('$_ruta/acceso_vestuario.png', AppColors.primarySoft, 'Vestuario', 'Tallas y entregas', '/vestuario'),
    const _Acceso('$_ruta/acceso_partes.png', AppColors.secondarySoft, 'Partes diarios', 'Resumen de jornada',
        '/partes-diarios', requiereTurno: false),
  ];

  /// Fichar según el estado del turno
  _Acceso get _fichar {
    if (!turno.activo) {
      return const _Acceso('$_ruta/acceso_fichar.png', AppColors.primarySoft, 'Iniciar turno', 'Fichar entrada',
          '/registro-horario', requiereTurno: false);
    }
    final DateTime? entrada = turno.entrada;
    return _Acceso(
      '$_ruta/acceso_fichar.png',
      AppColors.error.withValues(alpha: 0.10),
      'Finalizar turno',
      entrada != null ? 'Desde las ${DateFormat('HH:mm').format(entrada.toLocal())}' : 'Fichar salida',
      '/registro-horario',
      requiereTurno: false,
      colorTitulo: AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<_Acceso> accesos = <_Acceso>[_fichar, ..._resto];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Accesos rápidos', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: 12),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // Alto fijo (≈ 2/3 del anterior): no depende del ancho de pantalla
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 128,
          ),
          children: <Widget>[
            for (final _Acceso a in accesos) _AccesoTile(acceso: a, bloqueado: a.requiereTurno && !turno.activo),
          ],
        ),
      ],
    );
  }
}

/// Botón de acceso: ilustración grande centrada, título y subtítulo debajo
class _AccesoTile extends StatelessWidget {
  const _AccesoTile({required this.acceso, required this.bloqueado});

  final _Acceso acceso;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onTap: () => bloqueado ? avisarRequiereTurno(context, acceso.titulo) : context.push(acceso.ruta),
      child: Stack(
        children: <Widget>[
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _IlustracionAcceso(acceso: acceso, bloqueado: bloqueado),
                const SizedBox(height: 8),
                Text(
                  acceso.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.subtitle.copyWith(
                    fontSize: 15,
                    color: bloqueado ? AppColors.onSurfaceMuted : acceso.colorTitulo,
                  ),
                ),
                Text(
                  bloqueado ? 'Requiere turno' : acceso.subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(fontSize: 12, color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          if (bloqueado)
            const Positioned(
              top: 0,
              right: 0,
              child: Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.onSurfaceMuted),
            ),
        ],
      ),
    );
  }
}

/// Ilustración sobre círculo suave (en gris si el acceso está bloqueado)
class _IlustracionAcceso extends StatelessWidget {
  const _IlustracionAcceso({required this.acceso, required this.bloqueado});

  /// Matriz de saturación 0 (escala de grises por luminancia)
  static const ColorFilter _grises = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 0.55, 0, //
  ]);

  final _Acceso acceso;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final Widget imagen = Image.asset(acceso.imagen, width: 46, height: 46, cacheWidth: 138, fit: BoxFit.contain);
    return Container(
      width: 60,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bloqueado ? AppColors.surfaceSubtle : acceso.fondo,
        shape: BoxShape.circle,
      ),
      child: bloqueado ? ColorFiltered(colorFilter: _grises, child: imagen) : imagen,
    );
  }
}
