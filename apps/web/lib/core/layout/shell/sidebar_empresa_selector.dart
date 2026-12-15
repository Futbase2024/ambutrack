// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Empresa activa en el menú lateral.
///
/// Todos los usuarios ven el nombre de su empresa; solo el superadmin de
/// plataforma (RPC `fn_es_superadmin`) puede desplegarlo y cambiarla.
/// Al elegir otra empresa cambia `usuarios.empresa_id` y recarga la web entera,
/// porque la RLS filtra por esa empresa y los blocs/cachés no deben mezclar datos.
class SidebarEmpresaSelector extends StatelessWidget {
  const SidebarEmpresaSelector({required this.collapsed, super.key});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.select<AuthBloc, AuthState>((AuthBloc b) => b.state);
    if (auth is! AuthAuthenticated) {
      return const SizedBox.shrink();
    }
    return _EmpresaSelector(
      // Un usuario distinto (re-login) vuelve a comprobar si es superadmin
      key: ValueKey<String>(auth.user.uid),
      empresaActivaId: auth.user.empresaId,
      empresaNombre: auth.user.empresaNombre,
      collapsed: collapsed,
    );
  }
}

class _EmpresaSelector extends StatefulWidget {
  const _EmpresaSelector({
    required this.empresaActivaId,
    required this.empresaNombre,
    required this.collapsed,
    super.key,
  });

  final String? empresaActivaId;
  final String? empresaNombre;
  final bool collapsed;

  @override
  State<_EmpresaSelector> createState() => _EmpresaSelectorState();
}

class _EmpresaSelectorState extends State<_EmpresaSelector> {
  final EmpresasTenantRepository _repository = getIt<EmpresasTenantRepository>();
  List<EmpresaTenantEntity> _empresas = const <EmpresaTenantEntity>[];
  bool _esSuperadmin = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final bool esSuperadmin = await _repository.esSuperadmin();
      if (!esSuperadmin) {
        return;
      }
      final List<EmpresaTenantEntity> empresas = await _repository.getAll();
      if (!mounted) {
        return;
      }
      setState(() {
        _esSuperadmin = true;
        _empresas = empresas.where((EmpresaTenantEntity e) => e.activo).toList();
      });
    } catch (e) {
      // Si falla la comprobación, el selector simplemente no se muestra
      debugPrint('⚠️ SidebarEmpresaSelector: no se pudo cargar: $e');
    }
  }

  EmpresaTenantEntity? get _activa {
    for (final EmpresaTenantEntity e in _empresas) {
      if (e.id == widget.empresaActivaId) {
        return e;
      }
    }
    return null;
  }

  Future<void> _onSeleccionar(EmpresaTenantEntity destino) async {
    if (destino.id == widget.empresaActivaId) {
      return;
    }
    final bool? confirmado = await showSimpleConfirmationDialog(
      context: context,
      title: 'Cambiar de empresa',
      message: 'Vas a trabajar con los datos de "${destino.nombre}".\n'
          'La aplicación se recargará por completo para no mezclar datos entre empresas.',
      confirmText: 'Cambiar y recargar',
      icon: Icons.swap_horiz_rounded,
      iconColor: AppColors.warning,
      confirmButtonColor: AppColors.warning,
    );
    if (confirmado != true || !mounted) {
      return;
    }
    await _cambiar(destino);
  }

  Future<void> _cambiar(EmpresaTenantEntity destino) async {
    final NavigatorState navigator = Navigator.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => const AppLoadingOverlay(
        message: 'Cambiando de empresa...',
        color: AppColors.primary,
        icon: Icons.swap_horiz_rounded,
      ),
    ).ignore();
    try {
      await _repository.cambiarEmpresaActiva(destino.id);
      debugPrint('✅ SidebarEmpresaSelector: empresa activa → ${destino.nombre}, recargando');
      html.window.location.reload();
    } catch (e) {
      debugPrint('❌ SidebarEmpresaSelector: error al cambiar de empresa: $e');
      navigator.pop();
      if (!mounted) {
        return;
      }
      await showResultDialog(
        context: context,
        title: 'No se pudo cambiar de empresa',
        message: 'La empresa activa no se ha modificado. Inténtalo de nuevo.',
        details: e.toString(),
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String nombre = _activa?.nombre ?? widget.empresaNombre ?? 'Empresa';
    final bool puedeCambiar = _esSuperadmin && _empresas.isNotEmpty;
    final Widget chip = _EmpresaChip(nombre: nombre, collapsed: widget.collapsed, desplegable: puedeCambiar);
    return Container(
      padding: EdgeInsets.all(widget.collapsed ? 12 : 16),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
      child: !puedeCambiar
          ? Tooltip(message: nombre, child: chip)
          : PopupMenuButton<EmpresaTenantEntity>(
              tooltip: 'Cambiar empresa activa',
              offset: const Offset(0, 44),
              color: Colors.white,
              constraints: const BoxConstraints(minWidth: 240, maxWidth: 320, maxHeight: 420),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: AppColors.outline),
              ),
              onSelected: _onSeleccionar,
              itemBuilder: (BuildContext _) => <PopupMenuEntry<EmpresaTenantEntity>>[
                for (final EmpresaTenantEntity e in _empresas)
                  PopupMenuItem<EmpresaTenantEntity>(
                    value: e,
                    height: 38,
                    child: _EmpresaMenuItem(nombre: e.nombre, activa: e.id == widget.empresaActivaId),
                  ),
              ],
              child: chip,
            ),
    );
  }
}

/// Caja de 40 px con la empresa activa
class _EmpresaChip extends StatelessWidget {
  const _EmpresaChip({required this.nombre, required this.collapsed, required this.desplegable});

  final String nombre;
  final bool collapsed;
  final bool desplegable;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 12),
      decoration: BoxDecoration(
        color: AppColors.surfacePage,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outline),
      ),
      child: collapsed
          ? const Center(child: Icon(Icons.domain_rounded, size: 18, color: AppColors.primary))
          : Row(
              children: <Widget>[
                const Icon(Icons.domain_rounded, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                if (desplegable) const Icon(Icons.unfold_more_rounded, size: 18, color: AppColors.onSurfaceMuted),
              ],
            ),
    );
  }
}

class _EmpresaMenuItem extends StatelessWidget {
  const _EmpresaMenuItem({required this.nombre, required this.activa});

  final String nombre;
  final bool activa;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          activa ? Icons.check_circle_rounded : Icons.business_outlined,
          size: 17,
          color: activa ? AppColors.success : AppColors.gray500,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: activa ? FontWeight.w700 : FontWeight.w400,
              color: AppColors.gray800,
            ),
          ),
        ),
      ],
    );
  }
}
