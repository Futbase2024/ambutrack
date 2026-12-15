import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_pdf/ambutrack_pdf.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/professional_result_dialog.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/mi_cuadrante_cubit.dart';
import '../cubit/mi_cuadrante_registro_jornada.dart';
import '../cubit/mi_cuadrante_state.dart';

/// Botón que genera y comparte el registro de jornada del mes en PDF
class MiCuadranteRegistroPdfBoton extends StatefulWidget {
  const MiCuadranteRegistroPdfBoton({super.key, required this.state, required this.mes});

  final MiCuadranteState state;
  final DateTime mes;

  @override
  State<MiCuadranteRegistroPdfBoton> createState() => _MiCuadranteRegistroPdfBotonState();
}

class _MiCuadranteRegistroPdfBotonState extends State<MiCuadranteRegistroPdfBoton> {
  bool _generando = false;

  Future<void> _generar() async {
    final AuthState auth = context.read<AuthBloc>().state;
    final TPersonalEntity? personal = auth is AuthAuthenticated ? auth.personal : null;
    if (personal == null) {
      return;
    }
    final MiCuadranteCubit cubit = context.read<MiCuadranteCubit>();
    setState(() => _generando = true);
    try {
      final EmpresaParte empresa = await cubit.empresaParaPdf(personal.empresaId);
      final RegistroJornadaData datos = registroJornadaDelMes(
        state: widget.state,
        mes: widget.mes,
        personal: personal,
        empresa: empresa,
      );
      await RegistroJornadaPdf.compartir(
        <RegistroJornadaData>[datos],
        nombreArchivo: 'registro_jornada_${DateFormat('yyyy_MM').format(widget.mes)}.pdf',
      );
    } catch (e) {
      debugPrint('❌ [MiCuadrante] Error generando registro de jornada: $e');
      if (mounted) {
        await showProfessionalResultDialog(
          context,
          title: 'No se pudo generar el PDF',
          message: 'Ha ocurrido un error al generar el registro de jornada. Inténtalo de nuevo.',
          icon: Icons.error_outline,
          iconColor: AppColors.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _generando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _generando ? null : _generar,
        icon: _generando
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.picture_as_pdf_outlined),
        label: Text(_generando ? 'Generando…' : 'Registro de jornada del mes (PDF)'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.outline),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
