import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/config/routes/navegacion.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/parte_turno.dart';
import 'parte_formato.dart';

/// Tarjeta "Parte de hoy": vehículo, km, combustible, servicios y acción
class ParteHoyCard extends StatelessWidget {
  const ParteHoyCard({super.key, required this.parte, required this.hoy});

  /// null si aún no se ha iniciado turno hoy
  final ParteTurno? parte;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final ParteTurno? p = parte;
    return AppTarjeta(
      radio: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Parte de hoy · ${ParteFormato.diaCorto(hoy)}',
                      style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.primary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p == null ? 'Sin turno iniciado' : _titulo(p),
                      style: AppTextStyles.title.copyWith(height: 26 / 20, color: AppColors.onSurface),
                    ),
                  ],
                ),
              ),
              if (p != null) ...<Widget>[
                const SizedBox(width: 8),
                AppBadgeEstado(estilo: ParteFormato.estado(p)),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (p == null)
            Text(
              'Cuando inicies turno aquí verás los km, el combustible y los servicios del día.',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
            )
          else ...<Widget>[
            _ParteDatos(parte: p),
            if (p.observaciones.isNotEmpty) _ParteObservaciones(lineas: p.observaciones),
          ],
          const SizedBox(height: 12),
          _ParteHoyAcciones(abierto: p != null && !p.enviado, hoy: hoy),
        ],
      ),
    );
  }

  static String _titulo(ParteTurno p) {
    final String? matricula = p.inicio.vehiculoMatricula;
    return matricula == null || matricula.isEmpty ? 'Sin vehículo' : 'Ambulancia $matricula';
  }
}

/// Rejilla 2×2 con km, combustible y servicios
class _ParteDatos extends StatelessWidget {
  const _ParteDatos({required this.parte});

  final ParteTurno parte;

  @override
  Widget build(BuildContext context) {
    return _Seccion(
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: _Dato(etiqueta: 'Km iniciales', valor: ParteFormato.km(parte.inicio.kmInicial))),
              Expanded(child: _Dato(etiqueta: 'Km finales', valor: ParteFormato.km(parte.inicio.kmFinal))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _Dato(etiqueta: 'Combustible al inicio', valor: parte.inicio.combustible?.label ?? '—'),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Servicios realizados',
                  valor: ParteFormato.servicios(parte.serviciosRealizados),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Observaciones del parte (checklist con fallos, P-10)
class _ParteObservaciones extends StatelessWidget {
  const _ParteObservaciones({required this.lineas});

  final List<String> lineas;

  @override
  Widget build(BuildContext context) {
    return _Seccion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Observaciones', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          const SizedBox(height: 4),
          Text(lineas.join('\n'), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }
}

/// "Completar parte" (turno abierto → fichaje) o ver el detalle del día
class _ParteHoyAcciones extends StatelessWidget {
  const _ParteHoyAcciones({required this.abierto, required this.hoy});

  final bool abierto;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle estilo = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(Size.fromHeight(48)),
      shape: WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
      textStyle: const WidgetStatePropertyAll<TextStyle>(AppTextStyles.subtitle),
    );
    void verDetalle() => context.push('/partes-diarios/dia?fecha=${ParteFormato.fechaQuery(hoy)}');

    if (!abierto) {
      return OutlinedButton.icon(
        onPressed: verDetalle,
        style: estilo.copyWith(
          foregroundColor: const WidgetStatePropertyAll<Color>(AppColors.primary),
          side: const WidgetStatePropertyAll<BorderSide>(BorderSide(color: AppColors.outline)),
        ),
        icon: const Icon(Icons.description_outlined, size: 20),
        label: const Text('Ver detalle del día'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          onPressed: () => context.abrirRuta('/registro-horario'),
          style: estilo.copyWith(backgroundColor: const WidgetStatePropertyAll<Color>(AppColors.primary)),
          icon: const Icon(Icons.task_alt_rounded, size: 20),
          label: const Text('Completar parte'),
        ),
        TextButton(onPressed: verDetalle, child: const Text('Ver detalle del día')),
      ],
    );
  }
}

/// Bloque con línea divisoria superior
class _Seccion extends StatelessWidget {
  const _Seccion({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
      child: child,
    );
  }
}

/// Etiqueta pequeña + valor
class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 2),
        Text(
          valor,
          style: AppTextStyles.subtitle.copyWith(
            color: AppColors.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
