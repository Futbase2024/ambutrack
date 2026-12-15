import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_notificar_plantillas.dart';
import 'package:material_ui/material_ui.dart';

/// Cabecera: avatar con iniciales, destinatario y botón de cerrar.
class NotificarCabecera extends StatelessWidget {
  const NotificarCabecera({required this.nombre, required this.onCerrar, super.key});

  final String nombre;
  final VoidCallback onCerrar;

  String get _iniciales {
    final List<String> partes = nombre.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    return partes.take(2).map((String p) => p[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
      decoration: const BoxDecoration(
        color: AppColors.primarySurface,
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary,
            child: Text(
              _iniciales,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Enviar mensaje al conductor',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  nombre,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                const SizedBox(height: 2),
                const Row(
                  children: <Widget>[
                    Icon(Icons.phone_android, size: 14, color: AppColors.gray500),
                    SizedBox(width: 4),
                    Text(
                      'Notificación push a la app móvil',
                      style: TextStyle(fontSize: 12, color: AppColors.gray600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: onCerrar,
            icon: const Icon(Icons.close, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}

/// Título pequeño de cada sección del formulario.
class NotificarSeccion extends StatelessWidget {
  const NotificarSeccion(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        texto.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AppColors.gray500,
        ),
      ),
    );
  }
}

/// Selector de prioridad (Normal / Importante / Urgente).
class NotificarSelectorPrioridad extends StatelessWidget {
  const NotificarSelectorPrioridad({required this.valor, required this.onChanged, super.key});

  final PrioridadMensaje valor;
  final ValueChanged<PrioridadMensaje> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final PrioridadMensaje p in PrioridadMensaje.values) ...<Widget>[
          if (p != PrioridadMensaje.values.first) const SizedBox(width: 8),
          Expanded(child: _OpcionPrioridad(prioridad: p, seleccionada: p == valor, onTap: () => onChanged(p))),
        ],
      ],
    );
  }
}

class _OpcionPrioridad extends StatelessWidget {
  const _OpcionPrioridad({required this.prioridad, required this.seleccionada, required this.onTap});

  final PrioridadMensaje prioridad;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = prioridad.color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: seleccionada ? color.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: seleccionada ? color : AppColors.gray300, width: seleccionada ? 1.5 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(prioridad.icono, size: 18, color: seleccionada ? color : AppColors.gray500),
            const SizedBox(width: 6),
            Text(
              prioridad.etiqueta,
              style: TextStyle(
                fontSize: 13,
                fontWeight: seleccionada ? FontWeight.w700 : FontWeight.w500,
                color: seleccionada ? color : AppColors.gray700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mensajes rápidos agrupados por categoría.
class NotificarPlantillas extends StatefulWidget {
  const NotificarPlantillas({required this.onSeleccionar, super.key});

  final ValueChanged<String> onSeleccionar;

  @override
  State<NotificarPlantillas> createState() => _NotificarPlantillasState();
}

class _NotificarPlantillasState extends State<NotificarPlantillas> {
  int _categoria = 0;

  @override
  Widget build(BuildContext context) {
    final CategoriaPlantillas actual = kCategoriasPlantillas[_categoria];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (int i = 0; i < kCategoriasPlantillas.length; i++)
              ChoiceChip(
                avatar: Icon(kCategoriasPlantillas[i].icono, size: 16),
                label: Text(kCategoriasPlantillas[i].nombre, style: const TextStyle(fontSize: 12)),
                selected: i == _categoria,
                showCheckmark: false,
                selectedColor: AppColors.primarySurface,
                side: BorderSide(color: i == _categoria ? AppColors.primary : AppColors.gray300),
                onSelected: (_) => setState(() => _categoria = i),
              ),
          ],
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.gray200),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: <Widget>[
              for (final String p in actual.plantillas)
                _FilaPlantilla(texto: p, ultima: p == actual.plantillas.last, onTap: () => widget.onSeleccionar(p)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilaPlantilla extends StatelessWidget {
  const _FilaPlantilla({required this.texto, required this.ultima, required this.onTap});

  final String texto;
  final bool ultima;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          border: ultima ? null : const Border(bottom: BorderSide(color: AppColors.gray100)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(texto, style: const TextStyle(fontSize: 13, color: AppColors.gray800))),
            const Icon(Icons.north_west, size: 14, color: AppColors.gray400),
          ],
        ),
      ),
    );
  }
}

/// Simulación de cómo verá el conductor la notificación.
class NotificarVistaPrevia extends StatelessWidget {
  const NotificarVistaPrevia({required this.prioridad, required this.mensaje, super.key});

  final PrioridadMensaje prioridad;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final bool vacio = mensaje.trim().isEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: prioridad.color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: prioridad.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(prioridad.icono, size: 18, color: prioridad.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('AmbuTrack · ahora', style: TextStyle(fontSize: 11, color: AppColors.gray500)),
                const SizedBox(height: 2),
                Text(
                  prioridad.tituloPush,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                const SizedBox(height: 2),
                Text(
                  vacio ? 'Aquí aparecerá el texto del mensaje' : mensaje.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: vacio ? AppColors.gray400 : AppColors.gray700,
                    fontStyle: vacio ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
