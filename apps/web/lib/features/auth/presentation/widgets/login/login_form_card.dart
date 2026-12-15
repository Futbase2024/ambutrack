import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_event.dart';
import 'package:ambutrack_web/features/auth/presentation/widgets/login/login_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clave local donde se guarda el DNI/correo cuando se marca "Recordarme"
const String _kIdentificadorRecordado = 'login_identificador_recordado';

/// Tarjeta de acceso al sistema (login por DNI o correo)
class LoginFormCard extends StatefulWidget {
  const LoginFormCard({required this.isLoading, super.key});

  final bool isLoading;

  @override
  State<LoginFormCard> createState() => _LoginFormCardState();
}

class _LoginFormCardState extends State<LoginFormCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identificador = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscure = true;
  bool _recordar = false;

  static final RegExp _dniRegex = RegExp(r'^\d{8}[A-Za-z]?$');
  static final RegExp _emailRegex = RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,}$');

  @override
  void initState() {
    super.initState();
    _cargarRecordado();
  }

  Future<void> _cargarRecordado() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? guardado = prefs.getString(_kIdentificadorRecordado);
    if (!mounted || guardado == null) {
      return;
    }
    setState(() {
      _identificador.text = guardado;
      _recordar = true;
    });
  }

  Future<void> _guardarRecordado(String identificador) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_recordar) {
      await prefs.setString(_kIdentificadorRecordado, identificador);
    } else {
      await prefs.remove(_kIdentificadorRecordado);
    }
  }

  @override
  void dispose() {
    _identificador.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validarIdentificador(String? value) {
    final String v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Introduce tu DNI o correo electrónico';
    }
    if (!_dniRegex.hasMatch(v) && !_emailRegex.hasMatch(v)) {
      return 'Introduce un DNI o correo electrónico válido';
    }
    return null;
  }

  String? _validarPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Introduce tu contraseña';
    }
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  void _entrar() {
    if (widget.isLoading || !_formKey.currentState!.validate()) {
      return;
    }
    final String identificador = _identificador.text.trim();
    _guardarRecordado(identificador);
    final AuthBloc bloc = context.read<AuthBloc>();
    if (_dniRegex.hasMatch(identificador)) {
      debugPrint('🔐 LoginFormCard: login con DNI');
      bloc.add(AuthDniLoginRequested(dni: identificador, password: _password.text));
    } else {
      debugPrint('🔐 LoginFormCard: login con correo');
      bloc.add(AuthLoginRequested(email: identificador, password: _password.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
        boxShadow: const <BoxShadow>[BoxShadow(color: AppColors.cardShadow, blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Acceso al sistema', style: AppTypography.pageTitle),
              const SizedBox(height: 4),
              Text(
                'Introduce tu DNI o correo corporativo para acceder al centro de control.',
                style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
              ),
              const SizedBox(height: 24),
              LoginField(
                label: 'DNI o correo electrónico',
                controller: _identificador,
                icon: Icons.mail_outline_rounded,
                hint: '12345678A o usuario@empresa.es',
                validator: _validarIdentificador,
                autofillHints: const <String>[AutofillHints.username],
              ),
              const SizedBox(height: 16),
              LoginField(
                label: 'Contraseña',
                controller: _password,
                icon: Icons.lock_outline_rounded,
                obscure: _obscure,
                validator: _validarPassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _entrar(),
                autofillHints: const <String>[AutofillHints.password],
                suffix: IconButton(
                  tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  iconSize: 18,
                  color: AppColors.onSurfaceMuted,
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              const SizedBox(height: 20),
              _OpcionesRow(recordar: _recordar, onRecordar: (bool v) => setState(() => _recordar = v)),
              const SizedBox(height: 24),
              _EntrarButton(isLoading: widget.isLoading, onPressed: _entrar),
              const SizedBox(height: 24),
              const _CardFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpcionesRow extends StatelessWidget {
  const _OpcionesRow({required this.recordar, required this.onRecordar});

  final bool recordar;
  final ValueChanged<bool> onRecordar;

  void _mostrarAyudaPassword(BuildContext context) {
    showResultDialog(
      context: context,
      title: 'Restablecer contraseña',
      message: 'Las cuentas de acceso se gestionan desde la ficha de personal. '
          'Contacta con el administrador de tu empresa para que te asigne una nueva contraseña.',
      type: ResultType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        InkWell(
          onTap: () => onRecordar(!recordar),
          borderRadius: BorderRadius.circular(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: recordar,
                  onChanged: (bool? v) => onRecordar(v ?? false),
                  activeColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.outlineStrong),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(width: 8),
              Text('Recordarme', style: AppTypography.tableCell),
            ],
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: () => _mostrarAyudaPassword(context),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            '¿Has olvidado tu contraseña?',
            style: AppTypography.tableCell.copyWith(color: AppColors.primary, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _EntrarButton extends StatelessWidget {
  const _EntrarButton({required this.isLoading, required this.onPressed});

  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Entrar', style: AppTypography.bodySemibold.copyWith(color: Colors.white)),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                ],
              ),
      ),
    );
  }
}

class _CardFooter extends StatelessWidget {
  const _CardFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
      child: Row(
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text('Conexión segura cifrada', style: AppTypography.label)),
        ],
      ),
    );
  }
}
