import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/cupos_ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/documento_personal_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resumen de la situación de una persona: ausencia actual, próximas,
/// vacaciones que le quedan y documentos caducados o a punto de caducar
class SituacionPersonalState extends Equatable {
  const SituacionPersonalState({
    this.cargando = true,
    this.actual,
    this.proximas = const <AusenciaEntity>[],
    this.tipos = const <String, TipoAusenciaEntity>{},
    this.vacaciones,
    this.documentosAviso = const <DocumentoPersonalEntity>[],
    this.error,
  });

  final bool cargando;

  /// Ausencia (pendiente o aprobada) que cubre hoy; la aprobada tiene prioridad
  final AusenciaEntity? actual;

  /// Ausencias que empiezan después de hoy (ordenadas por fecha)
  final List<AusenciaEntity> proximas;
  final Map<String, TipoAusenciaEntity> tipos;

  /// Saldo de vacaciones del año en curso (null si el motivo no tiene cupo)
  final SaldoAusenciaEntity? vacaciones;

  /// Documentos caducados o que caducan pronto
  final List<DocumentoPersonalEntity> documentosAviso;
  final String? error;

  @override
  List<Object?> get props => <Object?>[cargando, actual, proximas, tipos, vacaciones, documentosAviso, error];
}

/// Carga el resumen de situación de [personalId]
class SituacionPersonalCubit extends Cubit<SituacionPersonalState> {
  SituacionPersonalCubit(this._ausencias, this._tipos, this._cupos, this._documentos, this.personalId)
    : super(const SituacionPersonalState());

  final AusenciaRepository _ausencias;
  final TipoAusenciaRepository _tipos;
  final CuposAusenciaRepository _cupos;
  final DocumentoPersonalRepository _documentos;
  final String personalId;

  /// Máximo de próximas ausencias que se muestran
  static const int maxProximas = 3;

  Future<void> cargar() async {
    final DateTime ahora = DateTime.now();
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
    try {
      final List<Object> r = await Future.wait(<Future<Object>>[
        _ausencias.getByPersonal(personalId),
        _tipos.getAll(),
        _cupos.getSaldos(personalId: personalId, anio: hoy.year),
        _documentos.getByPersonal(personalId),
      ]);
      if (isClosed) {
        return;
      }
      final List<AusenciaEntity> vivas =
          (r[0] as List<AusenciaEntity>)
              .where(
                (AusenciaEntity a) =>
                    a.activo &&
                    (a.estado == EstadoAusencia.aprobada || a.estado == EstadoAusencia.pendiente) &&
                    !_dia(a.fechaFin).isBefore(hoy),
              )
              .toList()
            ..sort((AusenciaEntity a, AusenciaEntity b) => a.fechaInicio.compareTo(b.fechaInicio));
      final List<AusenciaEntity> enCurso = vivas
          .where((AusenciaEntity a) => !_dia(a.fechaInicio).isAfter(hoy))
          .toList();
      emit(
        SituacionPersonalState(
          cargando: false,
          actual:
              enCurso.where((AusenciaEntity a) => a.estado == EstadoAusencia.aprobada).firstOrNull ??
              enCurso.firstOrNull,
          proximas: vivas.where((AusenciaEntity a) => _dia(a.fechaInicio).isAfter(hoy)).take(maxProximas).toList(),
          tipos: <String, TipoAusenciaEntity>{
            for (final TipoAusenciaEntity t in r[1] as List<TipoAusenciaEntity>) t.id: t,
          },
          vacaciones: (r[2] as List<SaldoAusenciaEntity>).where((SaldoAusenciaEntity s) => s.esVacaciones).firstOrNull,
          documentosAviso: _avisos(r[3] as List<DocumentoPersonalEntity>, hoy),
        ),
      );
    } catch (e) {
      debugPrint('❌ SituacionPersonalCubit: error al cargar la situación de $personalId: $e');
      if (!isClosed) {
        emit(SituacionPersonalState(cargando: false, error: 'No se pudo cargar la situación: $e'));
      }
    }
  }

  static DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

  static List<DocumentoPersonalEntity> _avisos(List<DocumentoPersonalEntity> docs, DateTime hoy) {
    return docs.where((DocumentoPersonalEntity d) {
        final EstadoDocumentoPersonal e = d.estado(hoy);
        return e == EstadoDocumentoPersonal.caducado || e == EstadoDocumentoPersonal.proximoACaducar;
      }).toList()
      ..sort((DocumentoPersonalEntity a, DocumentoPersonalEntity b) => a.fechaCaducidad!.compareTo(b.fechaCaducidad!));
  }
}
