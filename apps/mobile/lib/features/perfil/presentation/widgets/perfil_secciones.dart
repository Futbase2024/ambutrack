import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/routes/navegacion.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/logout_flow.dart';
import '../../../notificaciones/presentation/bloc/notificaciones_bloc.dart';
import '../../../notificaciones/presentation/bloc/notificaciones_state.dart';
import 'ajustes_dispositivo_card.dart';
import 'perfil_widgets.dart';

/// Páginas legales públicas (las mismas de App Store Connect)
const String _urlPrivacidad = 'https://emertrack.pages.dev/legal/privacidad';
const String _urlAyuda = 'https://emertrack.pages.dev/legal/soporte';

/// Sección "Datos personales": DNI, teléfono y email
class PerfilDatosPersonales extends StatelessWidget {
  const PerfilDatosPersonales({this.dni, this.telefono, this.email, super.key});

  final String? dni;
  final String? telefono;
  final String? email;

  static String _o(String? valor) => (valor == null || valor.trim().isEmpty) ? '—' : valor.trim();

  @override
  Widget build(BuildContext context) {
    return PerfilSeccion(
      titulo: 'Datos personales',
      children: <Widget>[
        PerfilDatoFila(icono: Icons.badge_outlined, etiqueta: 'DNI', valor: _o(dni)),
        PerfilDatoFila(icono: Icons.call_outlined, etiqueta: 'Teléfono', valor: _o(telefono)),
        PerfilDatoFila(icono: Icons.mail_outline_rounded, etiqueta: 'Email', valor: _o(email)),
      ],
    );
  }
}

/// Sección "Cuenta y preferencias"
class PerfilCuentaPreferencias extends StatelessWidget {
  const PerfilCuentaPreferencias({super.key});

  Future<void> _abrirUrl(String url) async {
    try {
      final bool ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) {
        debugPrint('⚠️ [Perfil] No se pudo abrir $url');
      }
    } catch (e) {
      debugPrint('❌ [Perfil] Error al abrir $url: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PerfilSeccion(
      titulo: 'Cuenta y preferencias',
      children: <Widget>[
        PerfilOpcionFila(
          icono: Icons.checkroom_rounded,
          titulo: 'Mi vestuario',
          onTap: () => context.abrirRuta('/vestuario'),
        ),
        PerfilOpcionFila(
          icono: Icons.notifications_none_rounded,
          titulo: 'Notificaciones',
          extra: const _ContadorNoLeidas(),
          onTap: () => context.abrirRuta('/notificaciones'),
        ),
        const AjustesDispositivoCard(),
        PerfilOpcionFila(
          icono: Icons.shield_outlined,
          titulo: 'Privacidad',
          destacada: false,
          onTap: () => _abrirUrl(_urlPrivacidad),
        ),
        PerfilOpcionFila(
          icono: Icons.help_outline_rounded,
          titulo: 'Ayuda',
          destacada: false,
          onTap: () => _abrirUrl(_urlAyuda),
        ),
      ],
    );
  }
}

/// Nº de notificaciones sin leer (solo si el bloc global está disponible)
class _ContadorNoLeidas extends StatelessWidget {
  const _ContadorNoLeidas();

  @override
  Widget build(BuildContext context) {
    NotificacionesBloc? bloc;
    try {
      bloc = context.read<NotificacionesBloc>();
    } catch (_) {
      bloc = null;
    }
    if (bloc == null) {
      return const SizedBox.shrink();
    }
    return BlocBuilder<NotificacionesBloc, NotificacionesState>(
      bloc: bloc,
      builder: (BuildContext context, NotificacionesState state) {
        final int total = state.maybeWhen(
          loaded: (_, int conteo, _) => conteo,
          error: (_, _, int? previo) => previo ?? 0,
          orElse: () => 0,
        );
        return total > 0 ? PerfilContador(valor: total) : const SizedBox.shrink();
      },
    );
  }
}

/// Botón rojo "Cerrar sesión" + versión de la app
class PerfilCerrarSesion extends StatelessWidget {
  const PerfilCerrarSesion({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ElevatedButton.icon(
          onPressed: () => iniciarLogout(context),
          icon: const Icon(Icons.logout_rounded, size: 20),
          label: const Text('Cerrar sesión', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.emergency,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 8),
        const _VersionApp(),
      ],
    );
  }
}

class _VersionApp extends StatelessWidget {
  const _VersionApp();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (BuildContext context, AsyncSnapshot<PackageInfo> snapshot) {
        final PackageInfo? info = snapshot.data;
        return Text(
          info == null ? '' : 'AmbuTrack v${info.version} (${info.buildNumber})',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.onSurfaceMuted,
            fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}
