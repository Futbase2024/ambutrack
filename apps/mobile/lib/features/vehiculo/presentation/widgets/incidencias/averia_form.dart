import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../auth/presentation/bloc/auth_state.dart';
import '../../bloc/incidencias/incidencias_bloc.dart';
import '../../bloc/incidencias/incidencias_event.dart';
import '../../bloc/incidencias/incidencias_state.dart';
import 'averia_campos.dart';
import 'averia_fotos.dart';
import 'averia_opciones.dart';
import 'averia_selectores.dart';

/// Formulario "Reportar avería" del vehículo asignado (diseño Stitch).
///
/// Título automático (categoría · gravedad), kilometraje opcional y hasta
/// 3 fotos. "No puede circular" guarda la avería con prioridad crítica.
class AveriaForm extends StatefulWidget {
  const AveriaForm({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  State<AveriaForm> createState() => _AveriaFormState();
}

class _AveriaFormState extends State<AveriaForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descripcion = TextEditingController();
  final TextEditingController _kilometraje = TextEditingController();

  CategoriaAveria? _categoria;
  GravedadAveria _gravedad = GravedadAveria.moderada;
  bool _noPuedeCircular = false;
  List<FotoAveria> _fotos = const <FotoAveria>[];

  @override
  void dispose() {
    _descripcion.dispose();
    _kilometraje.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final CategoriaAveria? categoria = _categoria;
    if (categoria == null) {
      _aviso('Falta la categoría', 'Elige qué tipo de avería tiene el vehículo.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final AuthState auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      _aviso('Sesión no válida', 'Vuelve a iniciar sesión para reportar la avería.', error: true);
      return;
    }
    if (_noPuedeCircular && await _confirmarInmovilizado() != true) return;
    if (!mounted) return;

    context.read<IncidenciasBloc>().add(
          IncidenciasCreateRequested(_construir(auth, categoria), fotos: _fotos),
        );
  }

  IncidenciaVehiculoEntity _construir(AuthAuthenticated auth, CategoriaAveria categoria) {
    final String nombre = auth.personal?.nombreCompleto ?? auth.user.nombreCompleto ?? auth.user.email;
    final double? km = double.tryParse(_kilometraje.text.trim());
    final DateTime ahora = DateTime.now();
    return IncidenciaVehiculoEntity(
      id: const Uuid().v4(),
      vehiculoId: widget.vehiculo.id,
      reportadoPor: auth.user.id,
      reportadoPorNombre: nombre.toUpperCase(),
      fechaReporte: ahora,
      tipo: categoria.tipo,
      prioridad: _noPuedeCircular ? PrioridadIncidencia.critica : _gravedad.prioridad,
      estado: EstadoIncidencia.reportada,
      titulo: tituloAveria(categoria, _gravedad, noPuedeCircular: _noPuedeCircular),
      descripcion: _descripcion.text.trim(),
      kilometrajeReporte: km != null && km > 0 ? km : null,
      empresaId: widget.vehiculo.empresaId,
      createdAt: ahora,
    );
  }

  Future<bool?> _confirmarInmovilizado() {
    return showProfessionalConfirmDialog(
      context,
      title: 'Vehículo inmovilizado',
      message: 'La avería se enviará como CRÍTICA y se avisará de inmediato a mantenimiento. ¿Confirmas que '
          'el vehículo no puede circular?',
      confirmLabel: 'Confirmar',
      cancelLabel: 'Cancelar',
      icon: Icons.block,
      iconColor: AppColors.emergency,
    );
  }

  void _aviso(String titulo, String mensaje, {bool error = false}) {
    showProfessionalResultDialog(
      context,
      title: titulo,
      message: mensaje,
      icon: error ? Icons.error_outline : Icons.warning_amber_rounded,
      iconColor: error ? AppColors.error : AppColors.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool enviando = context.select((IncidenciasBloc b) => b.state is IncidenciasLoading);
    return Form(
      key: _formKey,
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: <Widget>[
                const AveriaEtiqueta('Categoría'),
                CategoriaAveriaSelector(
                  seleccionada: _categoria,
                  onChanged: enviando ? null : (CategoriaAveria c) => setState(() => _categoria = c),
                ),
                const SizedBox(height: 24),
                const AveriaEtiqueta('Gravedad'),
                GravedadAveriaSelector(
                  seleccionada: _gravedad,
                  onChanged: enviando ? null : (GravedadAveria g) => setState(() => _gravedad = g),
                ),
                const SizedBox(height: 24),
                AveriaCamposTexto(
                  descripcionController: _descripcion,
                  kilometrajeController: _kilometraje,
                  enabled: !enviando,
                ),
                const SizedBox(height: 12),
                const AveriaEtiqueta('Fotos', trailing: 'Máximo ${AveriaFotosSelector.maximo}'),
                AveriaFotosSelector(
                  fotos: _fotos,
                  enabled: !enviando,
                  onChanged: (List<FotoAveria> f) => setState(() => _fotos = f),
                ),
                const SizedBox(height: 24),
                NoPuedeCircularSwitch(
                  valor: _noPuedeCircular,
                  onChanged: enviando ? null : (bool v) => setState(() => _noPuedeCircular = v),
                ),
              ],
            ),
          ),
          AveriaDockEnviar(enviando: enviando, onEnviar: _enviar),
        ],
      ),
    );
  }
}
