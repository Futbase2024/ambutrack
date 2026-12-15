import 'package:ambutrack_core_datasource/incidencias.dart';
import 'package:ambutrack_web/features/incidencias/domain/repositories/incidencia_repository.dart';
import 'package:ambutrack_web/features/incidencias/presentation/bloc/incidencia/incidencia_bloc.dart';
import 'package:ambutrack_web/features/incidencias/presentation/bloc/incidencia/incidencia_event.dart';
import 'package:ambutrack_web/features/incidencias/presentation/widgets/gestion/incidencia_gestion_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repo implements IncidenciaRepository {
  @override
  Future<List<IncidenciaEntity>> getAll() async => <IncidenciaEntity>[
        IncidenciaEntity(
          id: '1',
          createdAt: DateTime(2026, 11, 20),
          updatedAt: DateTime(2026, 11, 20),
          titulo: 'Rueda pinchada',
          categoria: CategoriaIncidencia.values.first,
          prioridad: PrioridadIncidencia.values.first,
          estado: EstadoIncidencia.values.first,
          fechaIncidencia: DateTime(2026, 11, 20, 10),
        ),
      ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('la pantalla de incidencias se pinta con su barra de filtros sin errores de layout', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(1800, 1000);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<IncidenciaBloc>(
          create: (_) => IncidenciaBloc(_Repo())..add(const IncidenciaLoadAllRequested()),
          child: const Scaffold(body: IncidenciaGestionView()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rueda pinchada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
