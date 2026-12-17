import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../registro_horario/domain/services/calculador_avisos_jornada.dart';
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
    this.icono,
    this.colorIcono = AppColors.primary,
    this.alerta = false,
  });

  /// Ilustración en `lib/assets/images/acceso_*.png` (256 px); vacía si usa [icono]
  final String imagen;

  /// Icono en lugar de ilustración (accesos sin imagen propia)
  final IconData? icono;
  final Color colorIcono;
  final Color fondo;
  final String titulo;
  final String subtitulo;
  final String ruta;
  final bool requiereTurno;
  final Color colorTitulo;

  /// Turno pasado de hora: tarjeta teñida, subtítulo en rojo y marca de alerta
  final bool alerta;
}

/// Cuadrícula 2×3 con los accesos más usados: ilustración grande centrada
///
/// "Fichar" cambia según el turno: sin turno → "Iniciar turno"; con turno →
/// "Finalizar turno" con la hora de entrada (o, pasada la salida prevista, en
/// alerta con el tiempo fuera de horario). Fichar y Partes diarios siempre
/// están disponibles; el resto necesita el turno iniciado (ilustración en
/// gris + candado y, al pulsarlos, se explica por qué).
///
/// Perfil de oficina ([oficina]): sin accesos de ambulancia (checklist,
/// caducidades, equipamiento ni partes); en su lugar, Notificaciones.
class HomeAccesosRapidos extends StatelessWidget {
  const HomeAccesosRapidos({super.key, required this.turno, this.oficina = false});

  final HomeDatosTurno turno;
  final bool oficina;

  static const String _ruta = 'lib/assets/images';

  static const _Acceso _miCuadrante = _Acceso('', AppColors.primarySoft, 'Mi cuadrante', 'Mis próximos turnos',
      '/mi-cuadrante', requiereTurno: false, icono: Icons.calendar_month_rounded);

  static const _Acceso _vestuario =
      _Acceso('$_ruta/acceso_vestuario.png', AppColors.primarySoft, 'Vestuario', 'Tallas y entregas', '/vestuario');

  static final List<_Acceso> _oficina = <_Acceso>[
    _miCuadrante,
    const _Acceso('$_ruta/acceso_vestuario.png', AppColors.primarySoft, 'Vestuario', 'Tallas y entregas', '/vestuario',
        requiereTurno: false),
    _Acceso('', AppColors.info.withValues(alpha: 0.12), 'Avisos', 'Notificaciones', '/notificaciones',
        requiereTurno: false, icono: Icons.notifications_none_rounded, colorIcono: AppColors.info),
  ];

  static final List<_Acceso> _resto = <_Acceso>[
    const _Acceso('$_ruta/acceso_checklist.png', AppColors.secondarySoft, 'Checklist', 'Revisión del vehículo',
        '/checklist-ambulancia'),
    _Acceso('$_ruta/acceso_caducidades.png', AppColors.warning.withValues(alpha: 0.12), 'Caducidades',
        'Material del vehículo', '/vehiculo/caducidades'),
    _Acceso('$_ruta/acceso_equipamiento.png', AppColors.info.withValues(alpha: 0.12), 'Equipamiento',
        'Inventario a bordo', '/vehiculo/equipamiento'),
    _vestuario,
    const _Acceso('$_ruta/acceso_partes.png', AppColors.secondarySoft, 'Partes diarios', 'Resumen de jornada',
        '/partes-diarios', requiereTurno: false),
    _miCuadrante,
  ];

  /// Fichar según el estado del turno
  _Acceso get _fichar {
    if (!turno.activo) {
      return const _Acceso('$_ruta/acceso_fichar.png', AppColors.primarySoft, 'Iniciar turno', 'Fichar entrada',
          '/registro-horario', requiereTurno: false);
    }
    final DateTime? entrada = turno.entrada;
    final int? excedido = turno.minutosExcedido(DateTime.now());
    if (excedido != null) {
      return _Acceso(
        '$_ruta/acceso_fichar.png',
        AppColors.error.withValues(alpha: 0.16),
        'Finalizar turno',
        // Corto para caber en media pantalla de móvil; la hora de fin ya sale en cabecera y pendientes
        'Pasado +${CalculadorAvisosJornada.formatearMinutos(excedido)}',
        '/registro-horario',
        requiereTurno: false,
        colorTitulo: AppColors.error,
        alerta: true,
      );
    }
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
    final List<_Acceso> accesos = <_Acceso>[_fichar, ...(oficina ? _oficina : _resto)];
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
    final bool alerta = acceso.alerta && !bloqueado;
    return AppTarjeta(
      colorBorde: alerta ? AppColors.error.withValues(alpha: 0.8) : null,
      colorFondo: alerta ? AppColors.error.withValues(alpha: 0.06) : null,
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
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12,
                    color: alerta ? AppColors.error : AppColors.onSurfaceMuted,
                    fontWeight: alerta ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
          if (alerta)
            const Positioned(
              top: 0,
              right: 0,
              child: Icon(Icons.error_rounded, size: 22, color: AppColors.error),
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
    final IconData? icono = acceso.icono;
    final Widget imagen = icono != null
        ? Icon(icono, size: 32, color: acceso.colorIcono)
        : Image.asset(acceso.imagen, width: 46, height: 46, cacheWidth: 138, fit: BoxFit.contain);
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
