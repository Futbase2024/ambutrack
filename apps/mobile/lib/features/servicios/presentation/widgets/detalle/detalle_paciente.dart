import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'detalle_acciones_externas.dart';
import 'detalle_seccion.dart';

/// Sección PACIENTE: identificación, aseguradora y teléfonos (tocar = llamar)
///
/// Las observaciones se muestran aparte, arriba, en `DetalleObservaciones`.
class DetallePaciente extends StatelessWidget {
  const DetallePaciente({super.key, required this.traslado, this.paciente});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  static bool _tiene(String? v) => v != null && v.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final PacienteEntity? p = paciente;
    return DetalleSeccion(
      icon: Icons.person,
      titulo: 'PACIENTE',
      color: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(traslado.pacienteNombre ?? 'No especificado', style: AppTextStyles.titleSmall),
          const SizedBox(height: 12),
          if (p != null) _DatosPaciente(paciente: p),
          if (p != null && _tiene(p.telefonoMovil)) _BotonLlamar(telefono: p.telefonoMovil!, icon: Icons.phone_android),
          if (p != null && _tiene(p.telefonoFijo)) _BotonLlamar(telefono: p.telefonoFijo!, icon: Icons.phone),
          if (p != null && _tiene(p.domicilioDireccion)) _Linea(Icons.home_outlined, p.domicilioDireccion!),
          if (p != null && _tiene(p.email)) _Linea(Icons.mail_outline, p.email!),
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
        if (DetallePaciente._tiene(p.documento)) _Linea(Icons.badge_outlined, '${p.tipoDocumento}: ${p.documento}'),
        _Linea(Icons.person_outline, '${p.edad} años • ${p.sexo}'),
        if (DetallePaciente._tiene(p.seguridadSocial)) _Linea(Icons.medical_services_outlined, 'SS: ${p.seguridadSocial}'),
        if (DetallePaciente._tiene(p.numHistoria)) _Linea(Icons.description_outlined, 'Historia: ${p.numHistoria}'),
        if (DetallePaciente._tiene(p.mutuaAseguradora))
          _Linea(
            Icons.health_and_safety_outlined,
            DetallePaciente._tiene(p.numPoliza)
                ? 'Mutua: ${p.mutuaAseguradora} · Póliza ${p.numPoliza}'
                : 'Mutua: ${p.mutuaAseguradora}',
          ),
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
