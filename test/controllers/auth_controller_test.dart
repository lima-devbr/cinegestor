import 'package:flutter_test/flutter_test.dart';
import 'package:cinegestor/controllers/auth_controller.dart';

void main() {
  group('AuthController Logic Tests', () {
    test('normalizeToEmail deve adicionar domínio institucional se fornecido apenas username', () {
      expect(AuthController.normalizeToEmail('admin'), equals('admin@cinegestor.com'));
      expect(AuthController.normalizeToEmail('carlos.silva'), equals('carlos.silva@cinegestor.com'));
      expect(AuthController.normalizeToEmail('usuario@gmail.com'), equals('usuario@gmail.com'));
      expect(AuthController.normalizeToEmail('  TESTE  '), equals('teste@cinegestor.com'));
      expect(AuthController.normalizeToEmail(''), equals(''));
    });

    test('toFirebasePassword deve garantir comprimento mínimo exigido pelo Firebase', () {
      expect(AuthController.toFirebasePassword('123'), equals('cine123'));
      expect(AuthController.toFirebasePassword('12345'), equals('cine12345'));
      expect(AuthController.toFirebasePassword('admin123'), equals('admin123'));
      expect(AuthController.toFirebasePassword('minhasenhasegura'), equals('minhasenhasegura'));
    });
  });
}
