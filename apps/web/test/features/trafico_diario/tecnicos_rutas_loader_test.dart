import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/tecnicos_rutas_loader.dart';
import 'package:flutter_test/flutter_test.dart';

TPersonalEntity _p(String id) => TPersonalEntity(id: id, nombre: id, apellidos: '');

void main() {
  final List<TPersonalEntity> activos = <TPersonalEntity>[_p('conductor'), _p('jefe'), _p('tes')];

  test('solo quedan quienes tienen turno con vehículo', () {
    final List<TPersonalEntity> r = TecnicosRutasLoader.filtrar(activos, <String>{'conductor', 'tes', 'baja'});
    expect(r.map((TPersonalEntity p) => p.id), <String>['conductor', 'tes']);
  });

  test('sin turnos con vehículo se muestra todo el personal activo', () {
    expect(TecnicosRutasLoader.filtrar(activos, <String>{}), activos);
  });
}
