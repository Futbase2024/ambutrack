import 'dart:async';
import 'dart:io';

import 'package:ambutrack_mobile/core/utils/error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('ErrorMapper.esErrorDeRed', () {
    test('detecta errores de red por tipo', () {
      expect(ErrorMapper.esErrorDeRed(const SocketException('x')), isTrue);
      expect(ErrorMapper.esErrorDeRed(TimeoutException('x')), isTrue);
    });

    test('detecta errores de red por texto (ClientException de http)', () {
      expect(ErrorMapper.esErrorDeRed(Exception('ClientException: Failed host lookup')), isTrue);
    });

    test('no confunde errores de servidor con errores de red', () {
      expect(ErrorMapper.esErrorDeRed(const PostgrestException(message: 'denied', code: '42501')), isFalse);
      expect(ErrorMapper.esErrorDeRed(StateError('x')), isFalse);
    });
  });

  group('ErrorMapper.mensaje', () {
    test('nunca expone el texto técnico', () {
      final String msg = ErrorMapper.mensaje(Exception('PostgrestException(code: 500, stack...)'));
      expect(msg, isNot(contains('Exception')));
      expect(msg, isNot(contains('500')));
    });

    test('sin conexión devuelve el mensaje de red sin prefijo de acción', () {
      final String msg = ErrorMapper.mensaje(const SocketException('x'), accion: 'cambiar el estado');
      expect(msg, contains('No hay conexión'));
      expect(msg, isNot(contains('No se pudo')));
    });

    test('permiso denegado (42501) con contexto de acción', () {
      final String msg = ErrorMapper.mensaje(
        const PostgrestException(message: 'denied', code: '42501'),
        accion: 'cambiar el estado',
      );
      expect(msg, startsWith('No se pudo cambiar el estado.'));
      expect(msg, contains('permiso'));
    });

    test('registro no encontrado (PGRST116)', () {
      expect(
        ErrorMapper.mensaje(const PostgrestException(message: 'x', code: 'PGRST116')),
        contains('ya no existe'),
      );
    });
  });
}
