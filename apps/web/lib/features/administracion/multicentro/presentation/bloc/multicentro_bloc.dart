import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_event.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_state.dart';
import 'package:ambutrack_web/features/usuarios/domain/repositories/usuarios_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// BLoC de la vista Multi-centro / Multi-empresa
@injectable
class MulticentroBloc extends Bloc<MulticentroEvent, MulticentroState> {
  MulticentroBloc(this._empresasRepository, this._usuariosRepository)
      : super(const MulticentroInitial()) {
    on<MulticentroLoadRequested>(_onLoadRequested);
    on<MulticentroEmpresaGuardarRequested>(_onGuardar);
    on<MulticentroEmpresaAltaRequested>(_onAlta);
  }

  final EmpresasTenantRepository _empresasRepository;
  final UsuariosRepository _usuariosRepository;

  Future<void> _onLoadRequested(
    MulticentroLoadRequested event,
    Emitter<MulticentroState> emit,
  ) async {
    emit(const MulticentroLoading());
    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        _empresasRepository.getAll(),
        _usuariosRepository.getAll(),
        _comprobarSuperadmin(),
      ]);
      final List<EmpresaTenantEntity> empresas = results[0] as List<EmpresaTenantEntity>;
      final List<UserEntity> usuarios = results[1] as List<UserEntity>;
      final bool esSuperadmin = results[2] as bool;
      debugPrint('✅ MulticentroBloc: ${empresas.length} empresas, ${usuarios.length} usuarios');
      emit(MulticentroLoaded(empresas: empresas, usuarios: usuarios, esSuperadmin: esSuperadmin));
    } catch (e) {
      debugPrint('❌ MulticentroBloc Error: $e');
      emit(MulticentroError(message: e.toString()));
    }
  }

  Future<void> _onGuardar(
    MulticentroEmpresaGuardarRequested event,
    Emitter<MulticentroState> emit,
  ) async {
    final MulticentroState previo = state;
    try {
      EmpresaTenantEntity empresa = event.empresa;
      if (event.logoBytes != null && event.logoExtension != null) {
        final String url = await _empresasRepository.subirLogo(
          empresaId: empresa.id,
          bytes: event.logoBytes!,
          extension: event.logoExtension!,
        );
        empresa = empresa.copyWith(logoUrl: () => url);
      } else if (event.quitarLogo) {
        await _empresasRepository.eliminarLogos(empresa.id);
        empresa = empresa.copyWith(logoUrl: () => null);
      }
      final EmpresaTenantEntity guardada = await _empresasRepository.update(empresa);
      debugPrint('✅ MulticentroBloc: empresa ${guardada.nombre} guardada');
      emit(MulticentroEmpresaGuardada(guardada));
      if (previo is MulticentroLoaded) {
        emit(
          MulticentroLoaded(
            empresas: <EmpresaTenantEntity>[
              for (final EmpresaTenantEntity e in previo.empresas)
                if (e.id == guardada.id) guardada else e,
            ],
            usuarios: previo.usuarios,
            esSuperadmin: previo.esSuperadmin,
          ),
        );
      } else {
        add(const MulticentroLoadRequested());
      }
    } catch (e) {
      debugPrint('❌ MulticentroBloc: error al guardar empresa: $e');
      emit(MulticentroGuardarError(e.toString()));
      emit(previo);
    }
  }

  /// Si la comprobación falla se trata como usuario normal (no bloquea la carga)
  Future<bool> _comprobarSuperadmin() async {
    try {
      return await _empresasRepository.esSuperadmin();
    } catch (e) {
      debugPrint('⚠️ MulticentroBloc: no se pudo comprobar superadmin: $e');
      return false;
    }
  }

  Future<void> _onAlta(
    MulticentroEmpresaAltaRequested event,
    Emitter<MulticentroState> emit,
  ) async {
    final MulticentroState previo = state;
    try {
      final String empresaId = await _empresasRepository.altaEmpresa(
        nombre: event.nombre,
        cif: event.cif,
        email: event.email,
        telefono: event.telefono,
        direccion: event.direccion,
      );
      debugPrint('✅ MulticentroBloc: empresa ${event.nombre} creada ($empresaId)');
      emit(MulticentroEmpresaCreada(empresaId: empresaId, nombre: event.nombre));
      // Recarga la lista sin pasar por Loading (evita parpadeo de la tabla)
      final List<EmpresaTenantEntity> empresas = await _empresasRepository.getAll();
      emit(
        MulticentroLoaded(
          empresas: empresas,
          usuarios: previo is MulticentroLoaded ? previo.usuarios : const <UserEntity>[],
          esSuperadmin: previo is MulticentroLoaded && previo.esSuperadmin,
        ),
      );
    } catch (e) {
      debugPrint('❌ MulticentroBloc: error en el alta de empresa: $e');
      emit(MulticentroGuardarError(e.toString()));
      emit(previo);
    }
  }
}
