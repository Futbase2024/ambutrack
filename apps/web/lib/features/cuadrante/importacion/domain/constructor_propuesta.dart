import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/traductor_codigos.dart';

/// Monta la [PropuestaImportacion] a partir de la hoja leída, las personas
/// emparejadas y el traductor de códigos.
class ConstructorPropuesta {
  const ConstructorPropuesta();

  /// [emparejamientos]: fila del Excel → id de personal. Las filas sin emparejar se ignoran.
  PropuestaImportacion construir({
    required HojaCuadrante hoja,
    required int anio,
    required int mes,
    required Map<int, String> emparejamientos,
    required TraductorCodigos traductor,
  }) {
    final int dias = _diasDelMes(anio, mes) < hoja.numeroDias ? _diasDelMes(anio, mes) : hoja.numeroDias;
    final List<TurnoPropuesto> turnos = <TurnoPropuesto>[];
    final List<AusenciaPropuesta> ausencias = <AusenciaPropuesta>[];
    final List<CeldaPendiente> desconocidas = <CeldaPendiente>[];
    final Set<String> personas = <String>{};

    for (final FilaCuadrante fila in hoja.filas) {
      final String? personalId = emparejamientos[fila.filaExcel];
      if (personalId == null) {
        continue;
      }
      personas.add(personalId);
      final _AcumuladorFila acc = _AcumuladorFila(personalId: personalId, anio: anio, mes: mes);
      for (int dia = 1; dia <= dias; dia++) {
        final CeldaTraducida celda = traductor.traducir(fila.codigos[dia] ?? '');
        acc.anadir(dia, celda);
        if (celda is CeldaDesconocida) {
          desconocidas.add(
            CeldaPendiente(filaExcel: fila.filaExcel, nombre: fila.nombre, dia: dia, codigo: celda.codigo),
          );
        }
      }
      acc.cerrar();
      turnos.addAll(acc.turnos);
      ausencias.addAll(acc.ausencias);
    }

    return PropuestaImportacion(
      anio: anio,
      mes: mes,
      personalIds: personas.toList(),
      turnos: turnos,
      ausencias: ausencias,
      desconocidas: desconocidas,
    );
  }

  static int _diasDelMes(int anio, int mes) => DateTime(anio, mes + 1, 0).day;
}

/// Recorre los días de una persona agrupando ausencias seguidas del mismo tipo
class _AcumuladorFila {
  _AcumuladorFila({required this.personalId, required this.anio, required this.mes});

  final String personalId;
  final int anio;
  final int mes;

  final List<TurnoPropuesto> turnos = <TurnoPropuesto>[];
  final List<AusenciaPropuesta> ausencias = <AusenciaPropuesta>[];

  CeldaAusencia? _actual;
  int _inicio = 0;
  int _fin = 0;

  void anadir(int dia, CeldaTraducida celda) {
    if (celda is CeldaAusencia) {
      if (_actual != null && _actual == celda && _fin == dia - 1) {
        _fin = dia;
        return;
      }
      cerrar();
      _actual = celda;
      _inicio = dia;
      _fin = dia;
      return;
    }
    cerrar();
    if (celda is CeldaTurno) {
      turnos.add(
        TurnoPropuesto(
          personalId: personalId,
          fecha: DateTime(anio, mes, dia),
          plantillaId: celda.plantillaId,
          codigo: celda.codigo,
        ),
      );
    }
  }

  void cerrar() {
    final CeldaAusencia? actual = _actual;
    if (actual == null) {
      return;
    }
    ausencias.add(
      AusenciaPropuesta(
        personalId: personalId,
        tipoAusenciaId: actual.tipoAusenciaId,
        codigo: actual.codigo,
        fechaInicio: DateTime(anio, mes, _inicio),
        fechaFin: DateTime(anio, mes, _fin),
        anioImputacion: actual.anioImputacion,
      ),
    );
    _actual = null;
  }
}
