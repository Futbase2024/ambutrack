import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_datos_tecnicos.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter/material.dart';

/// Pestaña "General": identificación, capacidad, mantenimiento y observaciones
class FichaTabGeneral extends StatelessWidget {
  const FichaTabGeneral({required this.vehiculo, super.key});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final VehiculoEntity v = vehiculo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FichaSeccion(
          title: 'Identificación',
          children: <Widget>[
            _DosColumnas(
              izquierda: <Widget>[
                FichaDato(label: 'Matrícula', value: v.matricula, mono: true),
                FichaDato(label: 'Nº interno', value: v.numeroInterno, mono: true),
                FichaDato(label: 'Alias', value: v.alias),
                FichaDato(label: 'Marca', value: v.marca),
                FichaDato(label: 'Modelo', value: v.modelo),
              ],
              derecha: <Widget>[
                FichaDato(label: 'Tipo', value: v.tipoVehiculo),
                FichaDato(label: 'Categoría', value: v.categoria),
                FichaDato(label: 'Clasificación', value: v.clasificacion),
                FichaDato(label: 'Homologación', value: v.homologacionSanitaria),
                FichaDato(label: 'Ubicación', value: v.ubicacionActual),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        FichaSeccion(
          title: 'Capacidad y adaptación',
          children: <Widget>[
            _DosColumnas(
              izquierda: <Widget>[
                FichaDato(label: 'Pasajeros', value: v.capacidadPasajeros?.toString()),
                FichaDato(label: 'Camillas', value: v.capacidadCamilla?.toString()),
                FichaDato(label: 'Carros', value: v.numeroCarros?.toString()),
              ],
              derecha: <Widget>[
                FichaDato(label: 'Silla eléctrica', value: flotaSiNo(value: v.tieneSillaElectrica)),
                FichaDato(label: 'Soporte silla eléctrica', value: flotaSiNo(value: v.tieneSoporteSillaElectrica)),
                FichaDato(label: 'Requiere CAP', value: flotaSiNo(value: v.requiereCap)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        FichaDatosTecnicos(
          ficha: v.fichaTecnica,
          columnas: (List<Widget> i, List<Widget> d) => _DosColumnas(izquierda: i, derecha: d),
        ),
        const SizedBox(height: 24),
        FichaSeccion(
          title: 'Mantenimiento programado',
          children: <Widget>[
            _DosColumnas(
              izquierda: <Widget>[
                FichaDato(label: 'Último mantenimiento', value: _fecha(v.ultimoMantenimiento)),
                FichaDato(label: 'Próximo mantenimiento', value: _fecha(v.proximoMantenimiento)),
              ],
              derecha: <Widget>[
                FichaDato(label: 'Km actuales', value: v.kmActual == null ? null : flotaKm(v.kmActual)),
                FichaDato(
                  label: 'Km próxima revisión',
                  value: v.kmProximoMantenimiento == null ? null : flotaKm(v.kmProximoMantenimiento),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        FichaSeccion(
          title: 'Observaciones',
          children: <Widget>[
            Text(
              (v.observaciones?.trim().isNotEmpty ?? false) ? v.observaciones!.trim() : 'Sin observaciones',
              style: AppTypography.body.copyWith(
                color: (v.observaciones?.trim().isNotEmpty ?? false) ? AppColors.onSurface : AppColors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Alta ${fichaFecha(v.createdAt)} · Última modificación ${fichaFecha(v.updatedAt)}',
              style: AppTypography.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
      ],
    );
  }

  static String? _fecha(DateTime? f) => f == null ? null : fichaFecha(f);
}

/// Dos columnas de datos que se apilan en anchos estrechos
class _DosColumnas extends StatelessWidget {
  const _DosColumnas({required this.izquierda, required this.derecha});

  final List<Widget> izquierda;
  final List<Widget> derecha;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth < 560) {
          return Column(children: <Widget>[...izquierda, ...derecha]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: Column(children: izquierda)),
            const SizedBox(width: 32),
            Expanded(child: Column(children: derecha)),
          ],
        );
      },
    );
  }
}
