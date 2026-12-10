import 'package:equatable/equatable.dart';

import 'cuadrante_jefatura_entity.dart';
import 'fichaje_jefatura_entity.dart';
import 'solicitud_personal_entity.dart';

/// Documento de un trabajador caducado o a punto de caducar
class DocumentoPersonalCaducidadEntity extends Equatable {
  const DocumentoPersonalCaducidadEntity({required this.documento, this.personalNombre, this.fechaCaducidad});

  final String documento;
  final String? personalNombre;
  final DateTime? fechaCaducidad;

  @override
  List<Object?> get props => <Object?>[documento, personalNombre, fechaCaducidad];
}

/// Fichaje (entrada/salida) de un trabajador
class RegistroFichajeEntity extends Equatable {
  const RegistroFichajeEntity({required this.tipo, required this.fechaHora, this.matricula, this.manual = false});

  /// 'entrada' o 'salida'
  final String tipo;
  final DateTime fechaHora;
  final String? matricula;
  final bool manual;

  @override
  List<Object?> get props => <Object?>[tipo, fechaHora, matricula, manual];
}

/// Datos extra de la ficha de un trabajador (RPC `fn_jp_ficha_personal`)
class FichaPersonalJefaturaEntity extends Equatable {
  const FichaPersonalJefaturaEntity({
    this.fichajes = const <RegistroFichajeEntity>[],
    this.documentos = const <DocumentoPersonalCaducidadEntity>[],
  });

  final List<RegistroFichajeEntity> fichajes;
  final List<DocumentoPersonalCaducidadEntity> documentos;

  @override
  List<Object?> get props => <Object?>[fichajes, documentos];
}

/// Resumen de Inicio del jefe de personal (RPC `fn_jp_resumen`)
class ResumenJefePersonalEntity extends Equatable {
  const ResumenJefePersonalEntity({
    required this.pendientes,
    required this.fichados,
    required this.ausentes,
    required this.huecos,
    this.cobertura = const <CoberturaFranjaEntity>[],
    this.fichajes = const <FichajeJefaturaEntity>[],
    this.solicitudes = const <SolicitudPersonalEntity>[],
    this.documentos = const <DocumentoPersonalCaducidadEntity>[],
  });

  final int pendientes;
  final int fichados;
  final int ausentes;
  final int huecos;
  final List<CoberturaFranjaEntity> cobertura;
  final List<FichajeJefaturaEntity> fichajes;
  final List<SolicitudPersonalEntity> solicitudes;
  final List<DocumentoPersonalCaducidadEntity> documentos;

  @override
  List<Object?> get props =>
      <Object?>[pendientes, fichados, ausentes, huecos, cobertura, fichajes, solicitudes, documentos];
}
