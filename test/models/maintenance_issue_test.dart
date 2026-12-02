import 'package:flutter_test/flutter_test.dart';
import 'package:cinegestor/models/maintenance_issue.dart';

void main() {
  group('MaintenanceIssue Model Tests', () {
    test('normalizeProblemType deve normalizar variações para os padrões oficiais', () {
      expect(MaintenanceIssue.normalizeProblemType('trocar capa assento'), equals('Capa de Assento Rasgada'));
      expect(MaintenanceIssue.normalizeProblemType('capa assento rasg.'), equals('Capa de Assento Rasgada'));
      expect(MaintenanceIssue.normalizeProblemType('capa rasgada'), equals('Capa de Assento Rasgada'));
      expect(MaintenanceIssue.normalizeProblemType('trocar capa encosto'), equals('Capa de Encosto Rasgada'));
      expect(MaintenanceIssue.normalizeProblemType('capa encosto rasg.'), equals('Capa de Encosto Rasgada'));
      expect(MaintenanceIssue.normalizeProblemType('sem mola'), equals('Sem Mola'));
      expect(MaintenanceIssue.normalizeProblemType('s/mola'), equals('Sem Mola'));
      expect(MaintenanceIssue.normalizeProblemType('poltrona s/ número'), equals('Poltrona sem Número'));
      expect(MaintenanceIssue.normalizeProblemType('poltrona sem número'), equals('Poltrona sem Número'));
      expect(MaintenanceIssue.normalizeProblemType('encosto solto'), equals('Encosto Solto'));
      expect(MaintenanceIssue.normalizeProblemType('assento solto'), equals('Assento Solto'));
      expect(MaintenanceIssue.normalizeProblemType('arremate solto'), equals('Arremate Solto'));
      expect(MaintenanceIssue.normalizeProblemType('pc-e'), equals('Porta-Copo Esquerdo'));
      expect(MaintenanceIssue.normalizeProblemType('pc-d'), equals('Porta-Copo Direito'));
      expect(MaintenanceIssue.normalizeProblemType('outro'), equals('Outros'));
      expect(MaintenanceIssue.normalizeProblemType('Capa Assento Rasg.: detalhe extra'), equals('Capa de Assento Rasgada'));
    });

    test('isBlockingProblem deve identificar apenas Encosto Solto e Assento Solto como bloqueantes', () {
      expect(MaintenanceIssue.isBlockingProblem('Encosto Solto'), isTrue);
      expect(MaintenanceIssue.isBlockingProblem('Assento Solto'), isTrue);
      expect(MaintenanceIssue.isBlockingProblem('encosto solto'), isTrue);
      expect(MaintenanceIssue.isBlockingProblem('assento solto'), isTrue);
      expect(MaintenanceIssue.isBlockingProblem('Capa Assento Rasg.'), isFalse);
      expect(MaintenanceIssue.isBlockingProblem('S/Mola'), isFalse);
      expect(MaintenanceIssue.isBlockingProblem('Arremate Solto'), isFalse);
      expect(MaintenanceIssue.isBlockingProblem('PC-E'), isFalse);
    });

    test('Identificação de Domínio (IssueDomain) e Labels', () {
      final seatIssue = MaintenanceIssue(
        roomId: '1',
        seatId: 'A1',
        problemType: 'Encosto Solto',
        urgency: 'high',
      );
      expect(seatIssue.domain, equals(IssueDomain.seat));
      expect(seatIssue.isSeatIssue, isTrue);
      expect(seatIssue.isLightingIssue, isFalse);
      expect(seatIssue.isGeneralIssue, isFalse);
      expect(seatIssue.isBlockingSeat, isTrue);
      expect(seatIssue.targetDisplayLabel, equals('Poltrona A1'));

      final ledIssue = MaintenanceIssue(
        roomId: '1',
        seatId: 'LED-01',
        problemType: 'Outros',
        urgency: 'low',
      );
      expect(ledIssue.domain, equals(IssueDomain.lighting));
      expect(ledIssue.isLightingIssue, isTrue);
      expect(ledIssue.targetDisplayLabel, equals('LED-01'));

      final commonSectorIssue = MaintenanceIssue(
        roomId: 'setor_bilheteria',
        seatId: 'GERAL-AR-COND',
        problemType: 'Outros',
        urgency: 'medium',
      );
      expect(commonSectorIssue.isCommonSector, isTrue);
      expect(commonSectorIssue.domain, equals(IssueDomain.climate));
      expect(commonSectorIssue.targetDisplayLabel, contains('Ar-Condicionado'));
    });

    test('Serialização e Desserialização (toJson / fromJson) completa', () {
      final now = DateTime(2026, 11, 23, 14, 30);
      final issue = MaintenanceIssue(
        id: '2159_1_A1_123456',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'A1',
        problemType: 'Capa Assento Rasg.',
        urgency: 'medium',
        notes: 'Troca solicitada',
        dateTime: now,
        reportedBy: 'Carlos Silva',
        reportedRole: 'operacao',
        status: IssueStatus.inProgress,
        assignedTo: 'João Técnico',
        assignedAt: now,
        partsUsed: ['1x Capa de Assento', '2x Parafuso / Porca'],
      );

      final json = issue.toJson();
      expect(json['id'], equals('2159_1_A1_123456'));
      expect(json['cinemaId'], equals('2159'));
      expect(json['status'], equals('inProgress'));
      expect(json['assignedTo'], equals('João Técnico'));
      expect(json['assignedAt'], equals(now.toIso8601String()));
      expect(json['partsUsed'], equals(['1x Capa de Assento', '2x Parafuso / Porca']));

      final reconstructed = MaintenanceIssue.fromJson(json);
      expect(reconstructed.id, equals(issue.id));
      expect(reconstructed.cinemaId, equals(issue.cinemaId));
      expect(reconstructed.roomId, equals(issue.roomId));
      expect(reconstructed.seatId, equals(issue.seatId));
      expect(reconstructed.status, equals(IssueStatus.inProgress));
      expect(reconstructed.isInProgress, isTrue);
      expect(reconstructed.isActive, isTrue);
      expect(reconstructed.assignedTo, equals('João Técnico'));
      expect(reconstructed.assignedAt, equals(now));
      expect(reconstructed.partsUsed, equals(['1x Capa de Assento', '2x Parafuso / Porca']));
    });

    test('Compatibilidade com status in_progress em snake_case do Firestore', () {
      final json = {
        'id': 'test_1',
        'cinemaId': '2159',
        'roomId': '1',
        'seatId': 'B2',
        'problemType': 'S/Mola',
        'urgency': 'low',
        'dateTime': DateTime.now().toIso8601String(),
        'status': 'in_progress',
      };

      final issue = MaintenanceIssue.fromJson(json);
      expect(issue.status, equals(IssueStatus.inProgress));
      expect(issue.isInProgress, isTrue);
      expect(issue.isActive, isTrue);
    });

    test('Compatibilidade com registros legados com boolean resolved', () {
      final jsonResolved = {
        'id': 'legacy_1',
        'cinemaId': '2159',
        'roomId': '1',
        'seatId': 'C3',
        'problemType': 'Arremate Solto',
        'urgency': 'low',
        'dateTime': DateTime.now().toIso8601String(),
        'resolved': true,
      };
      final issueResolved = MaintenanceIssue.fromJson(jsonResolved);
      expect(issueResolved.status, equals(IssueStatus.resolved));
      expect(issueResolved.resolved, isTrue);
      expect(issueResolved.isActive, isFalse);

      final jsonOpen = {
        'id': 'legacy_2',
        'cinemaId': '2159',
        'roomId': '1',
        'seatId': 'C4',
        'problemType': 'Arremate Solto',
        'urgency': 'low',
        'dateTime': DateTime.now().toIso8601String(),
        'resolved': false,
      };
      final issueOpen = MaintenanceIssue.fromJson(jsonOpen);
      expect(issueOpen.status, equals(IssueStatus.active));
      expect(issueOpen.isOpen, isTrue);
      expect(issueOpen.isActive, isTrue);
    });
  });
}
