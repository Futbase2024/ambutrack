import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';

/// Texto con las solicitudes creadas y las omitidas (una por línea)
String textoResultadoReposicion({
  required List<LineaResultadoReposicion> creadas,
  required List<LineaResultadoReposicion> omitidas,
  required String intro,
}) {
  final StringBuffer b = StringBuffer();
  if (creadas.isNotEmpty) {
    b.writeln(intro);
    for (final LineaResultadoReposicion c in creadas) {
      b.writeln('• ${c.producto}${c.cantidad == null ? '' : ' ×${c.cantidad}'}');
    }
  }
  if (omitidas.isNotEmpty) {
    if (b.isNotEmpty) {
      b.writeln();
    }
    b.writeln('Ya estaban pedidos (pendientes):');
    for (final LineaResultadoReposicion o in omitidas) {
      b.writeln('• ${o.producto}');
    }
  }
  return b.toString().trim();
}

/// Diálogo con el resultado del pedido: éxito, o aviso si todo estaba ya pedido
Future<void> mostrarResultadoPedido(BuildContext context, ResultadoPedidoReposicion r) {
  final bool algo = r.creadas.isNotEmpty;
  return showProfessionalResultDialog(
    context,
    title: algo ? 'Pedido enviado' : 'Nada nuevo que pedir',
    message: textoResultadoReposicion(
      creadas: r.creadas,
      omitidas: r.omitidas,
      intro: 'Farmacia ha recibido el aviso. Puedes seguirlo en "Mis solicitudes".',
    ),
    icon: algo ? Icons.check_circle_outline : Icons.info_outline,
    iconColor: algo ? AppColors.success : AppColors.info,
  );
}
