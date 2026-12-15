import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/anular_tramite_cubit.dart';
import '../cubit/saldos_tramites_cubit.dart';
import '../widgets/detalle/anular_tramite_barra.dart';
import '../widgets/detalle/tramite_justificante_fila.dart';
import '../widgets/detalle/tramite_resumen_card.dart';
import '../widgets/detalle/tramite_textos.dart';
import '../widgets/historial_timeline_widget.dart';
import '../widgets/lista/tramite_item.dart';

/// Detalle de un trámite (vacación o ausencia)
class TramiteDetallePage extends StatefulWidget {
  const TramiteDetallePage.vacacion({required this.vacacion, super.key}) : ausencia = null, tipoAusencia = null;

  const TramiteDetallePage.ausencia({required this.ausencia, required this.tipoAusencia, super.key}) : vacacion = null;

  final VacacionesEntity? vacacion;
  final AusenciaEntity? ausencia;
  final TipoAusenciaEntity? tipoAusencia;

  @override
  State<TramiteDetallePage> createState() => _TramiteDetallePageState();
}

class _TramiteDetallePageState extends State<TramiteDetallePage> {
  final UsuarioDataSource _usuarios = UsuarioDataSourceFactory.createSupabase();

  /// Calendario y cómputo de días de la empresa, para la duración
  final SaldosTramitesCubit _saldos = getIt<SaldosTramitesCubit>();
  String? _nombreSolicitante;

  /// Solo el propio trabajador puede anular, y solo si sigue pendiente
  late final bool _puedeAnular = _calcularPuedeAnular();

  @override
  void initState() {
    super.initState();
    _cargarNombreSolicitante();
    _saldos.cargar();
  }

  bool _calcularPuedeAnular() {
    final String estado = widget.vacacion?.estado ?? widget.ausencia?.estado.name ?? '';
    final AuthState auth = context.read<AuthBloc>().state;
    final String? miPersonalId = auth is AuthAuthenticated ? auth.personal?.id : null;
    final String? idPersonal = widget.vacacion?.idPersonal ?? widget.ausencia?.idPersonal;
    return estado.toLowerCase() == 'pendiente' && miPersonalId != null && miPersonalId == idPersonal;
  }

  @override
  void dispose() {
    _saldos.close();
    super.dispose();
  }

  Future<void> _cargarNombreSolicitante() async {
    try {
      final String idPersonal = widget.vacacion?.idPersonal ?? widget.ausencia!.idPersonal;
      final UserEntity? usuario = await _usuarios.getById(idPersonal);
      if (mounted) {
        setState(() => _nombreSolicitante = usuario?.nombreCompleto ?? '');
      }
    } catch (e) {
      debugPrint('❌ TramiteDetalle: error al cargar solicitante: $e');
      if (mounted) {
        setState(() => _nombreSolicitante = '');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SaldosTramitesCubit, SaldosTramitesState>(
      bloc: _saldos,
      builder: (BuildContext context, SaldosTramitesState saldos) {
        final _DatosTramite d = _DatosTramite.desde(widget, saldos.computoVacaciones);
        final String duracion = d.item.duracion(saldos.calendario);

        return Scaffold(
          backgroundColor: AppColors.surface,
          bottomNavigationBar: _puedeAnular
              ? BlocProvider<AnularTramiteCubit>(
                  create: (_) => getIt<AnularTramiteCubit>(),
                  child: widget.vacacion != null
                      ? AnularTramiteBarra.vacacion(vacacion: widget.vacacion!)
                      : AnularTramiteBarra.ausencia(ausencia: widget.ausencia!),
                )
              : null,
          body: Column(
            children: <Widget>[
              const AppCabecera(titulo: 'Detalle de trámite'),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: _Contenido(datos: d, duracion: duracion, solicitante: _nombreSolicitante),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Lista de tarjetas del detalle
class _Contenido extends StatelessWidget {
  const _Contenido({required this.datos, required this.duracion, required this.solicitante});

  final _DatosTramite datos;
  final String duracion;
  final String? solicitante;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        TramiteResumenCard(item: datos.item, duracion: duracion),
        const SizedBox(height: 12),
        HistorialTimelineWidget(
          fechaSolicitud: datos.fechaSolicitud,
          solicitadoPor: solicitante ?? '',
          estado: datos.estado,
          fechaAprobacion: datos.fechaAprobacion,
          aprobadoPor: datos.aprobadoPor,
        ),
        _Extras(datos: datos),
      ],
    );
  }
}

/// Motivo, observaciones / comentario del responsable y justificante (si existen)
class _Extras extends StatelessWidget {
  const _Extras({required this.datos});

  final _DatosTramite datos;

  static bool _hay(String? texto) => texto != null && texto.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final String? motivo = datos.motivo;
    final String? observaciones = datos.observaciones;
    final String? justificante = datos.justificantePath;
    // Las observaciones tras resolver son el comentario del responsable
    final bool resuelta = datos.fechaAprobacion != null;

    return Column(
      children: <Widget>[
        if (_hay(motivo)) TramiteTextoTarjeta(titulo: 'Motivo', texto: motivo!),
        if (_hay(observaciones) && resuelta) TramiteComentarioResponsable(texto: observaciones!),
        if (_hay(observaciones) && !resuelta) TramiteTextoTarjeta(titulo: 'Observaciones', texto: observaciones!),
        if (_hay(justificante)) TramiteJustificanteFila(path: justificante!, nombre: datos.justificanteNombre),
      ].map((Widget w) => Padding(padding: const EdgeInsets.only(top: 12), child: w)).toList(),
    );
  }
}

/// Datos unificados de vacación o ausencia
class _DatosTramite {
  const _DatosTramite({
    required this.item,
    required this.inicio,
    required this.fin,
    required this.estado,
    required this.fechaSolicitud,
    this.motivo,
    this.observaciones,
    this.aprobadoPor,
    this.fechaAprobacion,
    this.justificantePath,
    this.justificanteNombre,
  });

  factory _DatosTramite.desde(TramiteDetallePage w, ComputoDias computoVacaciones) {
    final VacacionesEntity? v = w.vacacion;
    if (v != null) {
      return _DatosTramite(
        item: TramiteItem.vacacion(v, computo: computoVacaciones),
        inicio: v.fechaInicio,
        fin: v.fechaFin,
        estado: v.estado,
        fechaSolicitud: v.fechaSolicitud ?? v.createdAt ?? DateTime.now(),
        observaciones: v.observaciones,
        aprobadoPor: v.aprobadoPor,
        fechaAprobacion: v.fechaAprobacion,
      );
    }
    final AusenciaEntity a = w.ausencia!;
    return _DatosTramite(
      item: TramiteItem.ausencia(a, <TipoAusenciaEntity>[if (w.tipoAusencia != null) w.tipoAusencia!]),
      inicio: a.fechaInicio,
      fin: a.fechaFin,
      estado: a.estado.name,
      fechaSolicitud: a.createdAt,
      motivo: a.motivo,
      observaciones: a.observaciones,
      aprobadoPor: a.aprobadoPor,
      fechaAprobacion: a.fechaAprobacion,
      justificantePath: a.documentoStoragePath,
      justificanteNombre: a.documentoAdjunto,
    );
  }

  final TramiteItem item;
  final DateTime inicio;
  final DateTime fin;
  final String estado;
  final DateTime fechaSolicitud;
  final String? motivo;
  final String? observaciones;
  final String? aprobadoPor;
  final DateTime? fechaAprobacion;
  final String? justificantePath;
  final String? justificanteNombre;
}
