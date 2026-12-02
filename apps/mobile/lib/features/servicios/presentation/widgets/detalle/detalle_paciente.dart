import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'detalle_acciones_externas.dart';
import 'detalle_seccion.dart';

/// Sección PACIENTE: datos, teléfonos (tocar = llamar) y observaciones médicas
class DetallePaciente extends StatelessWidget {
  const DetallePaciente({super.key, required this.traslado, this.paciente});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  static bool _tiene(String? v) => v != null && v.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final PacienteEntity? p = paciente;
    final String? obs = traslado.observacionesMedicas;
    return DetalleSeccion(
      icon: Icons.person,
      titulo: 'PACIENTE',
      color: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(traslado.pacienteNombre ?? 'No especificado', style: AppTextStyles.titleSmall),
          if (_tiene(obs)) ...<Widget>[
            const SizedBox(height: 12),
            _ObservacionesMedicas(texto: obs!),
          ],
          const SizedBox(height: 12),
          if (p != null) _DatosPaciente(paciente: p),
          if (p != null && _tiene(p.telefonoMovil)) _BotonLlamar(telefono: p.telefonoMovil!, icon: Icons.phone_android),
          if (p != null && _tiene(p.telefonoFijo)) _BotonLlamar(telefono: p.telefonoFijo!, icon: Icons.phone),
          if (p != null && _tiene(p.domicilioDireccion)) _Linea(Icons.home_outlined, p.domicilioDireccion!),
          if (_tiene(traslado.poblacionPaciente)) _Linea(Icons.location_city, traslado.poblacionPaciente!),
        ],
      ),
    );
  }
}

class _DatosPaciente extends StatelessWidget {
  const _DatosPaciente({required this.paciente});

  final PacienteEntity paciente;

  @override
  Widget build(BuildContext context) {
    final PacienteEntity p = paciente;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Linea(Icons.badge_outlined, '${p.tipoDocumento}: ${p.documento}'),
        _Linea(Icons.person_outline, '${p.edad} años • ${p.sexo}'),
        if (DetallePaciente._tiene(p.seguridadSocial)) _Linea(Icons.medical_services_outlined, 'SS: ${p.seguridadSocial}'),
        if (DetallePaciente._tiene(p.numHistoria)) _Linea(Icons.description_outlined, 'Historia: ${p.numHistoria}'),
      ],
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea(this.icon, this.texto);

  final IconData icon;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.gray600),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(child: Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700))),
        ],
      ),
    );
  }
}

/// Teléfono con botón grande de llamada (zona táctil ≥ 48 px)
class _BotonLlamar extends StatelessWidget {
  const _BotonLlamar({required this.telefono, required this.icon});

  final String telefono;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: OutlinedButton.icon(
        onPressed: () => DetalleAccionesExternas.llamar(context, telefono),
        icon: Icon(icon, size: 20),
        label: Text('Llamar · $telefono'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(double.infinity, 48),
          alignment: Alignment.centerLeft,
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
        ),
      ),
    );
  }
}

class _ObservacionesMedicas extends StatelessWidget {
  const _ObservacionesMedicas({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.medical_information, size: 20, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('OBSERVACIONES MÉDICAS', style: AppTextStyles.overline.copyWith(color: AppColors.warning)),
                const SizedBox(height: AppSizes.spacingXSmall),
                Text(texto, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
