import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/usuarios/presentation/widgets/form/usuario_form_data.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Selector de una ficha de Personal sin cuenta para crear su usuario.
///
/// Al elegir una persona rellena DNI, nombre, apellidos, email, teléfono y
/// empresa, y guarda su id para enlazar la cuenta con la ficha.
class UsuarioPersonalSelector extends StatefulWidget {
  const UsuarioPersonalSelector({
    required this.data,
    required this.puedeElegirEmpresa,
    required this.onChanged,
    super.key,
  });

  final UsuarioFormData data;

  /// Solo el admin cambia la empresa (al jefe de personal se la fija el servidor)
  final bool puedeElegirEmpresa;
  final VoidCallback onChanged;

  @override
  State<UsuarioPersonalSelector> createState() => _UsuarioPersonalSelectorState();
}

class _UsuarioPersonalSelectorState extends State<UsuarioPersonalSelector> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _personal = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  /// Personal activo sin cuenta: ni `tpersonal.usuario_id` ni `usuarios.personal_id`
  Future<void> _cargar() async {
    try {
      final SupabaseClient db = Supabase.instance.client;
      final List<dynamic> fichas = await db
          .from('tpersonal')
          .select('id, nombre, apellidos, dni, email, telefono, movil, empresa_id')
          .eq('activo', true)
          .isFilter('usuario_id', null)
          .order('apellidos');
      final List<dynamic> enlazados = await db.from('usuarios').select('personal_id').not('personal_id', 'is', null);
      final Set<String> conCuenta =
          enlazados.cast<Map<String, dynamic>>().map((Map<String, dynamic> u) => u['personal_id'] as String).toSet();
      if (!mounted) {
        return;
      }
      setState(() {
        _personal = fichas
            .cast<Map<String, dynamic>>()
            .where((Map<String, dynamic> p) => !conCuenta.contains(p['id']))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error al cargar personal sin cuenta: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSelect(String? id) {
    final UsuarioFormData data = widget.data..personalId = id;
    final Map<String, dynamic>? p = _personal.where((Map<String, dynamic> x) => x['id'] == id).firstOrNull;
    if (p != null) {
      data.dni.text = _texto(p['dni']).toUpperCase();
      data.nombre.text = _texto(p['nombre']).toUpperCase();
      data.apellidos.text = _texto(p['apellidos']).toUpperCase();
      data.email.text = _texto(p['email']).toLowerCase();
      data.telefono.text = _texto(p['movil']).isNotEmpty ? _texto(p['movil']) : _texto(p['telefono']);
      if (widget.puedeElegirEmpresa && p['empresa_id'] != null) {
        data.empresaId = p['empresa_id'] as String;
      }
    }
    widget.onChanged();
  }

  static String _texto(Object? v) => (v as String?)?.trim() ?? '';

  static String _etiqueta(Map<String, dynamic> p) {
    final String dni = _texto(p['dni']);
    final String nombre = '${_texto(p['apellidos'])}, ${_texto(p['nombre'])}'.toUpperCase();
    return dni.isEmpty ? nombre : '$nombre · $dni';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const GestionFormReadOnly(value: 'Cargando personal…');
    }
    if (_personal.isEmpty) {
      return const GestionFormReadOnly(value: 'Todo el personal activo tiene ya cuenta');
    }
    return GestionSearchField<String>(
      value: widget.data.personalId,
      hint: 'Buscar en Personal (opcional)',
      options: _personal
          .map((Map<String, dynamic> p) => GestionOption<String>(p['id'] as String, _etiqueta(p)))
          .toList(),
      onChanged: _onSelect,
    );
  }
}
