import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/asignar_cn_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/cima_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/cima/cima_busqueda_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Panel derecho del asistente: busca en CIMA el medicamento seleccionado y asigna la presentación elegida
class AsignarCnPanel extends StatefulWidget {
  const AsignarCnPanel({super.key});

  @override
  State<AsignarCnPanel> createState() => _AsignarCnPanelState();
}

class _AsignarCnPanelState extends State<AsignarCnPanel> {
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _buscarPara(context.read<AsignarCnCubit>().state.seleccionado);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Al cambiar de producto, propone un término y lanza la búsqueda
  void _buscarPara(ProductoEntity? producto) {
    if (producto == null) {
      context.read<CimaCubit>().limpiar();
      return;
    }
    _query.text = terminoCimaDesdeNombre(producto.nombre);
    _buscar();
  }

  void _buscar() {
    if (_query.text.trim().length >= 3) {
      context.read<CimaCubit>().buscarPorNombre(_query.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AsignarCnCubit, AsignarCnState>(
      listenWhen: (AsignarCnState a, AsignarCnState b) => a.seleccionadoId != b.seleccionadoId,
      listener: (BuildContext _, AsignarCnState s) => _buscarPara(s.seleccionado),
      child: Builder(
        builder: (BuildContext context) {
          final ProductoEntity? producto = context.select((AsignarCnCubit c) => c.state.seleccionado);
          if (producto == null) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text('En el catálogo', style: TextStyle(fontSize: 12, color: AppColors.gray500)),
              Text(
                producto.nombre,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _buscar(),
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Buscar en CIMA',
                  hintText: 'Nombre o principio activo (mín. 3 letras)',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _buscar),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _Candidatos(nombreCatalogo: producto.nombre)),
            ],
          );
        },
      ),
    );
  }
}

class _Candidatos extends StatelessWidget {
  const _Candidatos({required this.nombreCatalogo});

  final String nombreCatalogo;

  @override
  Widget build(BuildContext context) {
    final CimaState s = context.watch<CimaCubit>().state;
    final bool guardando = context.select((AsignarCnCubit c) => c.state.guardando);
    final List<PresentacionCimaEntity>? r = s.resultados;
    if (s.cargando || guardando) {
      return Center(
        child: AppLoadingIndicator(message: guardando ? 'Guardando CN...' : 'Consultando CIMA...', size: 80),
      );
    }
    if (s.error != null || r == null || r.isEmpty) {
      return Center(
        child: Text(
          s.error ??
              (r == null
                  ? 'Escribe un nombre y pulsa Intro.'
                  : 'No hay medicamentos comercializados con ese nombre. Prueba con el principio activo.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: s.error != null ? AppColors.error : AppColors.gray500),
        ),
      );
    }
    final Set<String> nums = numerosDe(nombreCatalogo);
    bool coincide(PresentacionCimaEntity p) => nums.isNotEmpty && nums.difference(numerosDe(p.nombre)).isEmpty;
    final List<PresentacionCimaEntity> orden = <PresentacionCimaEntity>[
      ...r.where(coincide),
      ...r.where((PresentacionCimaEntity p) => !coincide(p)),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: ListView.separated(
        itemCount: orden.length,
        separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
        itemBuilder: (BuildContext context, int i) => CimaPresentacionTile(
          presentacion: orden[i],
          destacada: coincide(orden[i]),
          onTap: orden[i].codigoNacional == null ? null : () => context.read<AsignarCnCubit>().asignar(orden[i]),
        ),
      ),
    );
  }
}
