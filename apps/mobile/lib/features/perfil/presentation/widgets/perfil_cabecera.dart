import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/repositories/perfil_repository.dart';

/// Cabecera azul del perfil: avatar de iniciales, nombre, puesto y empresa
class PerfilCabecera extends StatefulWidget {
  const PerfilCabecera({
    required this.nombre,
    this.puesto,
    this.empresaId,
    this.avatarUrl,
    super.key,
  });

  final String nombre;
  final String? puesto;
  final String? empresaId;
  final String? avatarUrl;

  @override
  State<PerfilCabecera> createState() => _PerfilCabeceraState();
}

class _PerfilCabeceraState extends State<PerfilCabecera> {
  late final Future<String?> _empresa = _cargarEmpresa();

  Future<String?> _cargarEmpresa() async {
    final String? id = widget.empresaId;
    if (id == null || id.isEmpty) {
      return null;
    }
    try {
      return await getIt<PerfilRepository>().obtenerNombreEmpresa(id);
    } catch (e) {
      debugPrint('⚠️ [PerfilCabecera] Empresa no disponible: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? puesto = widget.puesto;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.primary, AppColors.info],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
          child: Column(
            children: <Widget>[
              _Avatar(nombre: widget.nombre, avatarUrl: widget.avatarUrl),
              const SizedBox(height: 10),
              Text(
                widget.nombre.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: Colors.white,
                ),
              ),
              if (puesto != null && puesto.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  puesto,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: Colors.white),
                ),
              ],
              _EmpresaTexto(futuro: _empresa),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmpresaTexto extends StatelessWidget {
  const _EmpresaTexto({required this.futuro});

  final Future<String?> futuro;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: futuro,
      builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
        final String? empresa = snapshot.data;
        if (empresa == null || empresa.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            empresa,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        );
      },
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.nombre, this.avatarUrl});

  final String nombre;
  final String? avatarUrl;

  static String _iniciales(String nombre) {
    final List<String> partes =
        nombre.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (partes.isEmpty) {
      return '?';
    }
    if (partes.length == 1) {
      return partes.first[0].toUpperCase();
    }
    return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final String? url = avatarUrl;
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.2),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
        image: url != null ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover) : null,
      ),
      child: url == null
          ? Text(
              _iniciales(nombre),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
            )
          : null,
    );
  }
}
