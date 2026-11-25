import 'package:flutter_test/flutter_test.dart';
import 'package:cinegestor/models/app_user.dart';

void main() {
  group('AppUser Model & Permissions Tests', () {
    test('Permissões de cada papel (UserRole)', () {
      // Operações: cria em staging, não pode aprovar nem excluir nem exportar
      expect(UserRole.operacao.createsAsStaging, isTrue);
      expect(UserRole.operacao.canApproveStaging, isFalse);
      expect(UserRole.operacao.canResolveIssue, isFalse);
      expect(UserRole.operacao.canDeleteIssue, isFalse);
      expect(UserRole.operacao.canExportReports, isFalse);

      // Assistente / Supervisor: não cria em staging, não aprova, não exclui
      expect(UserRole.assistente.createsAsStaging, isFalse);
      expect(UserRole.assistente.canApproveStaging, isFalse);
      expect(UserRole.assistente.canExportReports, isTrue);

      // Encarregado: pode aprovar staging e resolver chamados, mas não exclui
      expect(UserRole.encarregado.canApproveStaging, isTrue);
      expect(UserRole.encarregado.canResolveIssue, isTrue);
      expect(UserRole.encarregado.canDeleteIssue, isFalse);
      expect(UserRole.encarregado.canManageUsers, isFalse);

      // Gerente: pode aprovar, excluir, gerenciar usuários da unidade
      expect(UserRole.gerente.canApproveStaging, isTrue);
      expect(UserRole.gerente.canDeleteIssue, isTrue);
      expect(UserRole.gerente.canManageUsers, isTrue);
      expect(UserRole.gerente.canSwitchCinema, isFalse);

      // Supervisor regional: gerencia cinemas e usuários
      expect(UserRole.supervisor.canSwitchCinema, isTrue);
      expect(UserRole.supervisor.canManageUsers, isTrue);

      // Admin: permissão irrestrita
      expect(UserRole.admin.canApproveStaging, isTrue);
      expect(UserRole.admin.canDeleteIssue, isTrue);
      expect(UserRole.admin.canManageUsers, isTrue);
      expect(UserRole.admin.canSwitchCinema, isTrue);
    });

    test('Serialização e Desserialização (toJson / fromJson)', () {
      const user = AppUser(
        id: 'user_123',
        name: 'Maria Encarregada',
        username: 'maria',
        email: 'maria@cinegestor.com',
        password: '',
        role: UserRole.encarregado,
        cinemaId: '2159',
        cinemaName: 'UCI Park Campo Grande',
        active: true,
      );

      final json = user.toJson();
      expect(json['id'], equals('user_123'));
      expect(json['role'], equals('encarregado'));
      expect(json['cinemaId'], equals('2159'));
      expect(json['active'], isTrue);

      final reconstructed = AppUser.fromJson(json);
      expect(reconstructed.id, equals(user.id));
      expect(reconstructed.role, equals(UserRole.encarregado));
      expect(reconstructed.cinemaName, equals('UCI Park Campo Grande'));
      expect(reconstructed.displayUsername, equals('maria'));
      expect(reconstructed.active, isTrue);
    });

    test('CinemaUnit helper de identificação de cinemas', () {
      expect(CinemaUnit.nameForId('2159'), equals('UCI Park Campo Grande'));
      expect(CinemaUnit.nameForId('2160'), equals('UCI New York City Center'));
      expect(CinemaUnit.nameForId('2161'), equals('UCI Kinoplex NorteShopping'));
      expect(CinemaUnit.nameForId('9999'), equals('Unidade 9999'));
    });
  });
}
