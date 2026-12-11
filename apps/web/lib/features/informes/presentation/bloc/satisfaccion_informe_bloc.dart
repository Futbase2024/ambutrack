import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/informes/domain/informe_calculos.dart';
import 'package:ambutrack_web/features/informes/domain/informe_filtro.dart';
import 'package:ambutrack_web/features/informes/domain/informe_models.dart';
import 'package:ambutrack_web/features/informes/domain/repositories/satisfaccion_repository.dart';
import 'package:ambutrack_web/features/informes/presentation/bloc/informe_bloc.dart';

/// Desglose de la tabla del informe
enum DesgloseSatisfaccion {
  mes('Por mes'),
  vehiculo('Por vehículo');

  const DesgloseSatisfaccion(this.label);

  final String label;
}

/// Datos que pinta el informe de satisfacción
class SatisfaccionInformeData {
  const SatisfaccionInformeData({
    required this.informe,
    required this.kpis,
    required this.aspectos,
    required this.desglose,
    required this.filas,
  });

  final InformeSatisfaccionEntity informe;
  final List<InformeKpi> kpis;

  /// Media (1-5) de cada aspecto y de la valoración global
  final List<InformeBarItem> aspectos;
  final DesgloseSatisfaccion desglose;
  final List<GrupoSatisfaccion> filas;
}

/// Formato de los indicadores del informe
abstract final class SatisfaccionFormato {
  static String media(double? v) => v == null ? '—' : InformeCalculos.decimal(v);

  static String porcentaje(double? v) => v == null ? '—' : '${InformeCalculos.decimal(v)} %';

  static String nps(double? v) => v == null ? '—' : '${v > 0 ? '+' : ''}${InformeCalculos.entero(v)}';

  /// `2026-12` → `dic 2026`
  static String mes(String clave) {
    final DateTime? d = DateTime.tryParse('$clave-01');
    return d == null ? clave : InformeCalculos.mes(d);
  }
}

/// BLoC del informe "Satisfacción del paciente".
///
/// Fuente: RPC `fn_informe_satisfaccion` (tabla `encuestas_satisfaccion` + traslados finalizados).
/// Se registra a mano en `initializeDependencies()`.
class SatisfaccionInformeBloc extends InformeBloc<InformeSatisfaccionEntity, SatisfaccionInformeData> {
  SatisfaccionInformeBloc(this._repository);

  /// Clave del filtro extra con el desglose de la tabla
  static const String kDesglose = 'desglose';

  final SatisfaccionRepository _repository;

  /// Filtro inicial: los tres últimos meses naturales (incluido el actual)
  static InformeFiltro filtroInicial() {
    final DateTime hoy = DateTime.now();
    return InformeFiltro.inicial().conRango(DateTime(hoy.year, hoy.month - 2), DateTime(hoy.year, hoy.month + 1, 0));
  }

  @override
  String get nombre => 'SatisfaccionInformeBloc';

  @override
  Future<InformeSatisfaccionEntity> cargar(InformeFiltro filtro) =>
      _repository.getInforme(desde: filtro.desde, hasta: filtro.hasta);

  @override
  SatisfaccionInformeData calcular(InformeSatisfaccionEntity raw, InformeFiltro filtro) {
    final DesgloseSatisfaccion desglose = filtro.extra(kDesglose) == DesgloseSatisfaccion.vehiculo.name
        ? DesgloseSatisfaccion.vehiculo
        : DesgloseSatisfaccion.mes;
    return SatisfaccionInformeData(
      informe: raw,
      kpis: _kpis(raw.resumen),
      aspectos: _aspectos(raw.resumen),
      desglose: desglose,
      filas: desglose == DesgloseSatisfaccion.vehiculo ? raw.porVehiculo : raw.porMes,
    );
  }

  static List<InformeKpi> _kpis(ResumenSatisfaccion r) {
    return <InformeKpi>[
      InformeKpi(
        label: 'Encuestas',
        valor: InformeCalculos.entero(r.encuestas),
        detalle: '${InformeCalculos.entero(r.rechazadas)} no quisieron responder',
      ),
      InformeKpi(
        label: 'Tasa de respuesta',
        valor: SatisfaccionFormato.porcentaje(r.tasaRespuesta),
        detalle: 'de ${InformeCalculos.entero(r.trasladosFinalizados)} traslados finalizados',
      ),
      InformeKpi(
        label: 'Valoración media',
        valor: r.mediaGlobal == null ? '—' : '${SatisfaccionFormato.media(r.mediaGlobal)} / 5',
        detalle: 'Valoración global del servicio',
      ),
      InformeKpi(
        label: 'NPS',
        valor: SatisfaccionFormato.nps(r.nps),
        detalle: '${r.promotores} promotores · ${r.pasivos} pasivos · ${r.detractores} detractores',
      ),
      InformeKpi(
        label: 'Quién responde',
        valor: '${r.respondidasPaciente} / ${r.respondidasAcompanante}',
        detalle: 'Paciente / acompañante',
      ),
    ];
  }

  static List<InformeBarItem> _aspectos(ResumenSatisfaccion r) {
    InformeBarItem item(String label, double? v) =>
        InformeBarItem(label: label, valor: v ?? 0, texto: SatisfaccionFormato.media(v));
    return <InformeBarItem>[
      item('Puntualidad', r.mediaPuntualidad),
      item('Trato del personal', r.mediaTrato),
      item('Confort del viaje', r.mediaConfort),
      item('Limpieza del vehículo', r.mediaLimpieza),
      item('Valoración global', r.mediaGlobal),
    ];
  }
}
