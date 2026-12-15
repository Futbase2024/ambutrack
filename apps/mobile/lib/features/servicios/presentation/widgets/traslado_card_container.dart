import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_state.dart';
import 'card/servicio_card.dart';

/// Envuelve [ServicioCard] y solo la reconstruye cuando cambia SU traslado,
/// no cuando cambia cualquier otro elemento de la lista.
class TrasladoCardContainer extends StatelessWidget {
  const TrasladoCardContainer({
    required this.trasladoId,
    required this.onTap,
    required this.onCambiarEstado,
    super.key,
  });

  final String trasladoId;
  final VoidCallback onTap;
  final void Function(EstadoTraslado)? onCambiarEstado;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrasladosBloc, TrasladosState>(
      buildWhen: (TrasladosState previo, TrasladosState actual) {
        if (actual is! TrasladosLoaded) return false;
        if (previo is! TrasladosLoaded) return true;
        // TrasladoEntity es Equatable: compara por valor
        return previo.getTrasladoById(trasladoId) != actual.getTrasladoById(trasladoId);
      },
      builder: (BuildContext context, TrasladosState state) {
        final TrasladoEntity? traslado = state is TrasladosLoaded ? state.getTrasladoById(trasladoId) : null;
        if (traslado == null) return const SizedBox.shrink();
        return ServicioCard(traslado: traslado, onTap: onTap, onCambiarEstado: onCambiarEstado);
      },
    );
  }
}
