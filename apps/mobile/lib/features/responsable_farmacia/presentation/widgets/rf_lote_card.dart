import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/rf_almacen_cubit.dart';
import '../utils/rf_formato.dart';
import '../utils/rf_linea_stock.dart';
import 'rf_transferir_sheet.dart';

/// Tarjeta de un lote del almacén: producto, lote y caducidad, estado y Transferir / Dar de baja
class RfLoteCard extends StatelessWidget {
  const RfLoteCard({super.key, required this.linea});

  final RfLineaStock linea;

  @override
  Widget build(BuildContext context) {
    final bool procesando = context.select((RfAlmacenCubit c) => c.state.procesando);
    final AppBadgeEstilo badge = rfEstiloLinea(linea);
    final bool caducado = linea.caducado;
    final bool pronto = !caducado && (linea.diasCaducidad ?? 999) <= rfDiasCaducaPronto;
    final DateTime? cad = linea.stock.fechaCaducidad;
    final String lote = linea.stock.tieneLote ? 'Lote ${linea.stock.lote}' : 'Sin lote';
    final String fecha = cad == null ? '' : ' · Cad. ${(caducado || pronto ? rfFechaCorta : rfMesAnio).format(cad)}';
    final int reservadas = linea.stock.cantidadReservada.floor();
    return AppTarjeta(
      colorBorde: caducado
          ? AppColors.error.withValues(alpha: 0.4)
          : (pronto ? AppColors.warning.withValues(alpha: 0.4) : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(linea.producto, style: JefaturaTexto.labelLg),
                    if (linea.codigoNacional != null)
                      Text(
                        'CN ${linea.codigoNacional}',
                        style: JefaturaTexto.monoMd.copyWith(color: AppColors.onSurfaceMuted),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      '$lote$fecha',
                      style: JefaturaTexto.monoMd.copyWith(
                        color: caducado ? AppColors.emergency : AppColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(estilo: badge),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  caducado
                      ? 'Retirar: ${rfUds(linea.disponible)}'
                      : 'Disponible: ${rfUds(linea.disponible)}${reservadas > 0 ? ' · $reservadas reservadas' : ''}',
                  style: JefaturaTexto.labelMd,
                ),
              ),
              if (caducado)
                _BotonTonal(
                  texto: 'Dar de baja',
                  fondo: AppColors.error.withValues(alpha: 0.1),
                  color: AppColors.onSurface,
                  onPressed: procesando || linea.disponible <= 0 ? null : () => _darDeBaja(context),
                )
              else
                _BotonTonal(
                  texto: 'Transferir',
                  fondo: AppColors.primarySoft,
                  color: AppColors.primary,
                  onPressed: procesando || linea.disponible <= 0 ? null : () => mostrarTransferirSheet(context, linea),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _darDeBaja(BuildContext context) async {
    final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: 'Dar de baja el lote',
      message: 'Se retiran ${rfUds(linea.disponible)} de ${linea.producto} '
          '(${linea.stock.tieneLote ? 'lote ${linea.stock.lote}' : 'sin lote'}) por caducidad. '
          'No se puede deshacer.',
      confirmLabel: 'Dar de baja',
      icon: Icons.delete_forever,
      iconColor: AppColors.emergency,
    );
    if (ok != true) {
      return;
    }
    final String? error = await cubit.darDeBaja(linea);
    if (!context.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: error == null ? 'Lote dado de baja' : 'No se ha podido dar de baja',
      message: error ?? 'El stock del almacén se ha actualizado y queda registrado en los movimientos.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }
}

class _BotonTonal extends StatelessWidget {
  const _BotonTonal({required this.texto, required this.fondo, required this.color, required this.onPressed});

  final String texto;
  final Color fondo;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: fondo,
        foregroundColor: color,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: JefaturaTexto.labelMd,
      ),
      child: Text(texto),
    );
  }
}
