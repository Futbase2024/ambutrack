import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/stock_vestuario/presentation/widgets/gestion/solicitudes_vestuario/solicitud_vestuario_dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Obtiene la URL firmada (bucket privado) de una ruta guardada en `fotos_urls`
typedef AveriaUrlFoto = Future<String> Function(String ruta);

/// Miniaturas de las fotos que adjunta el conductor desde la app móvil.
/// Al pulsar una se abre a tamaño completo con zoom.
class AveriaFotos extends StatelessWidget {
  const AveriaFotos({required this.rutas, required this.urlFoto, required this.titulo, super.key});

  final List<String> rutas;
  final AveriaUrlFoto urlFoto;

  /// Título del diálogo de ampliación (p. ej. la matrícula)
  final String titulo;

  @override
  Widget build(BuildContext context) {
    if (rutas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Text('Sin fotos adjuntas', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted)),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (int i = 0; i < rutas.length; i++)
            _Miniatura(
              key: ValueKey<String>(rutas[i]),
              ruta: rutas[i],
              urlFoto: urlFoto,
              titulo: '$titulo · foto ${i + 1} de ${rutas.length}',
            ),
        ],
      ),
    );
  }
}

class _Miniatura extends StatefulWidget {
  const _Miniatura({required this.ruta, required this.urlFoto, required this.titulo, super.key});

  final String ruta;
  final AveriaUrlFoto urlFoto;
  final String titulo;

  @override
  State<_Miniatura> createState() => _MiniaturaState();
}

class _MiniaturaState extends State<_Miniatura> {
  static const double _lado = 96;

  late final Future<String> _url = widget.urlFoto(widget.ruta);

  void _ampliar() {
    showDialog<void>(
      context: context,
      builder: (BuildContext _) => SolicitudFotoDialog(url: _url, titulo: widget.titulo),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _ampliar,
        child: Container(
          width: _lado,
          height: _lado,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(10),
          ),
          child: FutureBuilder<String>(
            future: _url,
            builder: (BuildContext context, AsyncSnapshot<String> snap) {
              if (snap.hasError) {
                return const _IconoFallo();
              }
              if (!snap.hasData) {
                return const Center(
                  child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                );
              }
              return Image.network(
                snap.data!,
                fit: BoxFit.cover,
                errorBuilder: (BuildContext _, Object _, StackTrace? _) => const _IconoFallo(),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _IconoFallo extends StatelessWidget {
  const _IconoFallo();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.error));
  }
}
