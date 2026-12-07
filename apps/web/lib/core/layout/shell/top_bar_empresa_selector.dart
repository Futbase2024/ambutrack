// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Selector de empresa activa de la barra superior.
///
/// Solo se pinta para superadmin de plataforma (RPC `fn_es_superadmin`).
/// Al elegir otra empresa cambia `usuarios.empresa_id` y recarga la web entera,
/// porque la RLS filtra por esa empresa y los blocs/cachés no deben mezclar datos.
class TopBarEmpresaSelector extends StatelessWidget {
  const TopBarEmpresaSelector({super.key});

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
    );
  }
}

class _EmpresaSelector extends StatefulWidget {
  const _EmpresaSelector({required this.empresaActivaId, super.key});

  final String? empresaActivaId;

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
      debugPrint('⚠️ TopBarEmpresaSelector: no se pudo cargar: $e');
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
      debugPrint('✅ TopBarEmpresaSelector: empresa activa → ${destino.nombre}, recargando');
      html.window.location.reload();
    } catch (e) {
      debugPrint('❌ TopBarEmpresaSelector: error al cambiar de empresa: $e');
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
    if (!_esSuperadmin || _empresas.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<EmpresaTenantEntity>(
        tooltip: 'Empresa activa (superadmin)',
        offset: const Offset(0, 40),
        color: Colors.white,
        constraints: const BoxConstraints(minWidth: 240, maxWidth: 320, maxHeight: 420),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.gray200),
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
        child: _EmpresaChip(nombre: _activa?.nombre ?? 'Seleccionar empresa'),
      ),
    );
  }
}

/// Chip compacto con la empresa activa
class _EmpresaChip extends StatelessWidget {
  const _EmpresaChip({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.business_rounded, size: 15, color: AppColors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.expand_more, size: 16, color: AppColors.primary),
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
