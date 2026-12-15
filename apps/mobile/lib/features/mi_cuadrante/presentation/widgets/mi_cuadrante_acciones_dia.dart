import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../tramites/presentation/bloc/ausencias_bloc.dart';
import '../../../tramites/presentation/cubit/saldos_tramites_cubit.dart';
import '../../../tramites/presentation/pages/solicitar_ausencia_page.dart';

/// Acciones sobre un día del cuadrante (hoy o futuro): solicitar una ausencia
/// con la fecha ya puesta. Al volver se llama a [onVuelta] para recargar.
Future<void> mostrarAccionesDia(
  BuildContext context, {
  required DateTime fecha,
  required VoidCallback onVuelta,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surfaceCard,
    builder: (BuildContext sheetContext) => SafeArea(
      top: false,
      child: _AccionesDia(
        fecha: fecha,
        onSolicitarAusencia: () async {
          Navigator.of(sheetContext).pop();
          await _abrirSolicitud(context, fecha);
          onVuelta();
        },
      ),
    ),
  );
}

Future<void> _abrirSolicitud(BuildContext context, DateTime fecha) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AusenciasBloc>(create: (_) => getIt<AusenciasBloc>()),
          BlocProvider<SaldosTramitesCubit>(create: (_) => getIt<SaldosTramitesCubit>()..cargar()),
        ],
        child: SolicitarAusenciaPage(fecha: fecha),
      ),
    ),
  );
}

class _AccionesDia extends StatelessWidget {
  const _AccionesDia({required this.fecha, required this.onSolicitarAusencia});

  final DateTime fecha;
  final VoidCallback onSolicitarAusencia;

  @override
  Widget build(BuildContext context) {
    final String dia = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(fecha);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${dia[0].toUpperCase()}${dia.substring(1)}',
            style: AppTextStyles.titleSmall.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_busy_outlined, color: AppColors.primary),
            title: const Text('Solicitar ausencia este día'),
            subtitle: const Text('Asuntos propios, permiso, cita médica...'),
            trailing: const Icon(Icons.chevron_right, color: AppColors.gray400),
            onTap: onSolicitarAusencia,
          ),
        ],
      ),
    );
  }
}
