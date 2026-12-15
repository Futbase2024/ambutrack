import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';

final DateFormat formatoFechaIts = DateFormat('dd/MM/yyyy');

/// Color del estado: vigente verde, próxima/crítica ámbar, caducada/desfavorable rojo, sin ITS gris
Color colorEstadoIts(ItsEstado estado) {
  return switch (estado) {
    ItsEstado.vigente => AppColors.success,
    ItsEstado.proxima || ItsEstado.critica => AppColors.warning,
    ItsEstado.caducada || ItsEstado.desfavorable => AppColors.error,
    ItsEstado.sinIts => AppColors.inactive,
  };
}

/// Badge del estado de la ITS (con los días que faltan si vence pronto)
AppBadgeEstilo estiloEstadoIts(ItsEstado estado, {int? dias}) {
  return switch (estado) {
    ItsEstado.vigente => AppBadgeEstilo.ok(estado.etiqueta),
    ItsEstado.proxima || ItsEstado.critica => AppBadgeEstilo.aviso(
      dias == null ? estado.etiqueta : (dias == 0 ? 'Vence hoy' : 'Vence en $dias d'),
    ),
    ItsEstado.caducada || ItsEstado.desfavorable => AppBadgeEstilo.error(estado.etiqueta),
    ItsEstado.sinIts => AppBadgeEstilo.neutro(estado.etiqueta),
  };
}

/// Badge del resultado de una inspección
AppBadgeEstilo estiloResultadoIts(ItsResultado resultado) {
  return switch (resultado) {
    ItsResultado.favorable => AppBadgeEstilo.ok(resultado.etiqueta),
    ItsResultado.favorableConDeficiencias => AppBadgeEstilo.aviso(resultado.etiqueta),
    ItsResultado.desfavorable => AppBadgeEstilo.error(resultado.etiqueta),
  };
}

/// true si la ITS requiere atención (vence pronto, caducada o desfavorable)
bool itsRequiereAtencion(ItsEstado estado) => estado != ItsEstado.vigente && estado != ItsEstado.sinIts;

/// Matrícula (y marca/modelo si hay) de una fila de estado
String etiquetaEstadoIts(ItsEstadoVehiculoEntity e) {
  final String mm = e.marcaModelo;
  return mm.isEmpty ? e.matricula.toUpperCase() : '${e.matricula.toUpperCase()} · $mm';
}

/// Fecha de vencimiento propuesta: inspección + intervalo (null si es desfavorable)
DateTime? vencimientoPropuesto(DateTime inspeccion, int meses, ItsResultado resultado) {
  if (resultado == ItsResultado.desfavorable) {
    return null;
  }
  return DateTime(inspeccion.year, inspeccion.month + meses, inspeccion.day);
}

/// Filtros de la lista de ITS de la flota
enum FiltroIts {
  todos('Todos'),
  atencion('Próximas'),
  bloqueados('Caducadas'),
  sinIts('Sin ITS'),
  vigentes('Vigentes');

  const FiltroIts(this.etiqueta);

  final String etiqueta;

  bool admite(ItsEstado e) => switch (this) {
    FiltroIts.todos => true,
    FiltroIts.atencion => e == ItsEstado.proxima || e == ItsEstado.critica,
    FiltroIts.bloqueados => e.bloqueaAsignacion,
    FiltroIts.sinIts => e == ItsEstado.sinIts,
    FiltroIts.vigentes => e == ItsEstado.vigente,
  };
}
