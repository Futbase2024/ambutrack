import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../registro_horario/presentation/utils/turno_activo.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Acceso rápido de la cuadrícula de Inicio
class _Acceso {
  const _Acceso(this.icon, this.color, this.fondo, this.titulo, this.ruta, {this.requiereTurno = true});

  final IconData icon;
  final Color color;
  final Color fondo;
  final String titulo;
  final String ruta;
  final bool requiereTurno;
}

/// Cuadrícula de 2 columnas con los accesos más usados
///
/// Fichar y Partes diarios siempre están disponibles; el resto necesita el
/// turno iniciado (se atenúan y, al pulsarlos, se explica por qué).
class HomeAccesosRapidos extends StatelessWidget {
  const HomeAccesosRapidos({super.key, required this.turnoActivo});

  final bool turnoActivo;

  static final List<_Acceso> _accesos = <_Acceso>[
    const _Acceso(Icons.fingerprint_rounded, AppColors.primary, AppColors.primarySoft, 'Fichar', '/registro-horario',
        requiereTurno: false),
    const _Acceso(Icons.fact_check_outlined, AppColors.secondary, AppColors.secondarySoft, 'Checklist ambulancia',
        '/checklist-ambulancia'),
    _Acceso(Icons.event_busy_outlined, AppColors.warning, AppColors.warning.withValues(alpha: 0.15), 'Caducidades',
        '/vehiculo/caducidades'),
    _Acceso(Icons.medical_services_outlined, AppColors.info, AppColors.info.withValues(alpha: 0.15), 'Equipamiento',
        '/vehiculo/equipamiento'),
    const _Acceso(Icons.checkroom_outlined, AppColors.primary, AppColors.primarySoft, 'Vestuario', '/vestuario'),
    const _Acceso(Icons.assignment_outlined, AppColors.secondary, AppColors.secondarySoft, 'Partes diarios',
        '/partes-diarios', requiereTurno: false),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Accesos rápidos', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.9,
          children: <Widget>[
            for (final _Acceso a in _accesos)
              _AccesoTile(acceso: a, bloqueado: a.requiereTurno && !turnoActivo),
          ],
        ),
      ],
    );
  }
}

/// Botón de acceso: icono en cuadrado de color arriba y etiqueta abajo
class _AccesoTile extends StatelessWidget {
  const _AccesoTile({required this.acceso, required this.bloqueado});

  final _Acceso acceso;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: bloqueado ? 0.5 : 1,
      child: AppTarjeta(
        padding: const EdgeInsets.all(12),
        onTap: () => bloqueado ? avisarRequiereTurno(context, acceso.titulo) : context.push(acceso.ruta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: acceso.fondo, borderRadius: BorderRadius.circular(10)),
              child: Icon(acceso.icon, size: 22, color: acceso.color),
            ),
            Text(
              acceso.titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
