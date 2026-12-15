import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated, AuthState;
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../cubit/historico_incidencias_cubit.dart';
import '../widgets/historico/historico_cabecera.dart';
import '../widgets/historico/historico_filtro.dart';
import '../widgets/historico/historico_lista.dart';

/// Histórico de servicios del conductor: búsqueda por paciente, rango de
/// fechas y filtro "Con incidencia", agrupado por día
class ServiciosHistoricoPage extends StatelessWidget {
  const ServiciosHistoricoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<TrasladosBloc>(create: (_) => getIt<TrasladosBloc>()),
        BlocProvider<HistoricoIncidenciasCubit>(create: (_) => getIt<HistoricoIncidenciasCubit>()),
      ],
      child: const _HistoricoView(),
    );
  }
}

class _HistoricoView extends StatefulWidget {
  const _HistoricoView();

  @override
  State<_HistoricoView> createState() => _HistoricoViewState();
}

class _HistoricoViewState extends State<_HistoricoView> {
  final TextEditingController _busqueda = TextEditingController();
  late DateTime _desde;
  late DateTime _hasta;
  bool _soloIncidencias = false;

  @override
  void initState() {
    super.initState();
    // Por defecto: el mes en curso hasta hoy
    final ({DateTime desde, DateTime hasta}) rango = HistoricoFiltro.mesEnCurso(DateTime.now());
    _desde = rango.desde;
    _hasta = rango.hasta;
    _busqueda.addListener(() => setState(() {}));
    _recargar();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  bool get _esMesAnterior {
    final ({DateTime desde, DateTime hasta}) anterior = HistoricoFiltro.mesAnterior(DateTime.now());
    return _desde == anterior.desde && _hasta == anterior.hasta;
  }

  /// Pide al servidor los traslados del conductor y sus incidencias en el rango
  void _recargar() {
    final AuthState authState = context.read<AuthBloc>().state;
    final String? idConductor = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (idConductor == null) return;
    context.read<TrasladosBloc>().add(CargarHistoricoTraslados(idConductor: idConductor, desde: _desde, hasta: _hasta));
    context.read<HistoricoIncidenciasCubit>().cargar(desde: _desde, hasta: _hasta);
  }

  void _cambiarRango(({DateTime desde, DateTime hasta}) rango) {
    setState(() {
      _desde = rango.desde;
      _hasta = rango.hasta;
    });
    _recargar();
  }

  Future<void> _elegirRango() async {
    final DateTime hoy = HistoricoFiltro.dia(DateTime.now());
    final DateTimeRange? elegido = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: hoy,
      initialDateRange: DateTimeRange(start: _desde, end: _hasta.isAfter(hoy) ? hoy : _hasta),
      locale: const Locale('es', 'ES'),
      helpText: 'Elige el periodo',
    );
    if (elegido != null) _cambiarRango((desde: elegido.start, hasta: elegido.end));
  }

  /// Alterna entre el mes anterior completo y el mes en curso
  void _alternarMesAnterior() {
    final DateTime ahora = DateTime.now();
    _cambiarRango(_esMesAnterior ? HistoricoFiltro.mesEnCurso(ahora) : HistoricoFiltro.mesAnterior(ahora));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          HistoricoCabecera(
            busqueda: _busqueda,
            desde: _desde,
            hasta: _hasta,
            esMesAnterior: _esMesAnterior,
            soloIncidencias: _soloIncidencias,
            onElegirRango: _elegirRango,
            onMesAnterior: _alternarMesAnterior,
            onIncidencias: () => setState(() => _soloIncidencias = !_soloIncidencias),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: BlocBuilder<HistoricoIncidenciasCubit, Set<String>>(
                builder: (BuildContext context, Set<String> conIncidencia) =>
                    BlocBuilder<TrasladosBloc, TrasladosState>(
                  builder: (BuildContext context, TrasladosState state) => _Cuerpo(
                    state: state,
                    traslados: _filtrar(state, conIncidencia),
                    conIncidencia: conIncidencia,
                    tituloResumen: HistoricoFiltro.tituloResumen(_desde, _hasta),
                    hayFiltros: _soloIncidencias || _busqueda.text.trim().isNotEmpty,
                    onRecargar: _recargar,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<TrasladoEntity> _filtrar(TrasladosState state, Set<String> conIncidencia) => state is TrasladosLoaded
      ? HistoricoFiltro.aplicar(
          state.traslados,
          desde: _desde,
          hasta: _hasta,
          busqueda: _busqueda.text,
          conIncidencia: _soloIncidencias ? conIncidencia : null,
        )
      : const <TrasladoEntity>[];
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({
    required this.state,
    required this.traslados,
    required this.conIncidencia,
    required this.tituloResumen,
    required this.hayFiltros,
    required this.onRecargar,
  });

  final TrasladosState state;
  final List<TrasladoEntity> traslados;
  final Set<String> conIncidencia;
  final String tituloResumen;
  final bool hayFiltros;
  final VoidCallback onRecargar;

  @override
  Widget build(BuildContext context) {
    final TrasladosState s = state;
    if (s is TrasladosError) return AppErrorState(message: s.message, onRetry: onRecargar);
    if (s is! TrasladosLoaded) return const AppListSkeleton();

    return RefreshIndicator(
      onRefresh: () async => onRecargar(),
      child: traslados.isEmpty
          ? AppEmptyState(
              icon: Icons.history_outlined,
              title: 'No hay servicios',
              message: hayFiltros
                  ? 'Ningún servicio coincide con la búsqueda o el filtro'
                  : 'No tienes servicios en el periodo seleccionado',
            )
          : HistoricoLista(traslados: traslados, conIncidencia: conIncidencia, tituloResumen: tituloResumen),
    );
  }
}
