import 'package:ambutrack_web/core/preferencias_rejilla/preferencias_rejilla_store.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias del shell (menú lateral y modo pantalla completa).
///
/// - Plegado y grupos abiertos: solo en este navegador.
/// - Favoritos: por usuario en Supabase (`user_grid_preferences`), con copia
///   local para pintarlos al instante mientras llega la versión remota.
class ShellPreferences extends ChangeNotifier {
  ShellPreferences._();

  static final ShellPreferences instance = ShellPreferences._();

  static const String _kCollapsed = 'shell.collapsed';
  static const String _kFavoritos = 'shell.favoritos';
  static const String _kExpanded = 'shell.expanded';

  /// Clave en `user_grid_preferences` para los favoritos del menú
  static const String _kRemoto = 'shell.menu';
  static const String _kRutas = 'favoritos';

  bool _loaded = false;
  bool _collapsed = false;
  List<String> _favoritos = <String>[];
  Set<String> _expanded = <String>{};

  bool get collapsed => _collapsed;

  /// Modo pantalla completa: sin menú lateral ni barra superior (no se
  /// guarda; lo activa una pantalla y lo quita al salir de ella)
  bool _pantallaCompleta = false;

  bool get pantallaCompleta => _pantallaCompleta;

  void setPantallaCompleta({required bool value}) {
    if (_pantallaCompleta == value) {
      return;
    }
    _pantallaCompleta = value;
    notifyListeners();
  }

  /// Rutas marcadas como favoritas (orden de inserción)
  List<String> get favoritos => List<String>.unmodifiable(_favoritos);
  bool isFavorito(String route) => _favoritos.contains(route);
  bool isExpanded(String key) => _expanded.contains(key);

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      _collapsed = p.getBool(_kCollapsed) ?? false;
      _favoritos = p.getStringList(_kFavoritos) ?? <String>[];
      _expanded = (p.getStringList(_kExpanded) ?? <String>[]).toSet();
      notifyListeners();
    } catch (e) {
      debugPrint('⚠️ ShellPreferences: no se pudieron cargar: $e');
    }
    await _cargarFavoritosRemotos();
  }

  /// Los favoritos de Supabase mandan sobre la copia local. Si aún no hay
  /// nada remoto se sube lo local (migración de cuando solo se guardaban
  /// en el navegador).
  Future<void> _cargarFavoritosRemotos() async {
    final Map<String, dynamic>? config = await PreferenciasRejillaStore.instance.load(_kRemoto);
    final Object? rutas = config?[_kRutas];
    if (rutas is List) {
      _favoritos = rutas.whereType<String>().toList();
      notifyListeners();
      await _save((SharedPreferences p) => p.setStringList(_kFavoritos, _favoritos));
    } else if (_favoritos.isNotEmpty) {
      _guardarFavoritosRemotos();
    }
  }

  void _guardarFavoritosRemotos() {
    PreferenciasRejillaStore.instance.save(
      _kRemoto,
      <String, dynamic>{_kRutas: List<String>.of(_favoritos)},
    );
  }

  /// Al cerrar sesión: el siguiente usuario debe cargar sus propios favoritos
  Future<void> reset() async {
    _loaded = false;
    _favoritos = <String>[];
    notifyListeners();
    await _save((SharedPreferences p) => p.remove(_kFavoritos));
  }

  Future<void> toggleCollapsed() async {
    _collapsed = !_collapsed;
    notifyListeners();
    await _save((SharedPreferences p) => p.setBool(_kCollapsed, _collapsed));
  }

  Future<void> toggleFavorito(String route) async {
    if (_favoritos.contains(route)) {
      _favoritos.remove(route);
    } else {
      _favoritos.add(route);
    }
    notifyListeners();
    _guardarFavoritosRemotos();
    await _save((SharedPreferences p) => p.setStringList(_kFavoritos, _favoritos));
  }

  Future<void> setExpanded(String key, {required bool expanded}) async {
    expanded ? _expanded.add(key) : _expanded.remove(key);
    notifyListeners();
    await _save((SharedPreferences p) => p.setStringList(_kExpanded, _expanded.toList()));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (e) {
      debugPrint('⚠️ ShellPreferences: no se pudo guardar: $e');
    }
  }
}
