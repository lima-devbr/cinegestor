import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cinegestor/controllers/room_controller.dart';
import 'package:cinegestor/models/room.dart';
import 'package:cinegestor/models/seat.dart';
import 'package:cinegestor/models/maintenance_issue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RoomController Unit Tests', () {
    late RoomController controller;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      controller = RoomController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('Estado inicial padrão do RoomController', () {
      expect(controller.rooms, isEmpty);
      expect(controller.issues, isEmpty);
      expect(controller.activeIssues, isEmpty);
      expect(controller.selectRoom, isNull);
      expect(controller.activeCinemaId, equals('2159'));
      expect(controller.isLoading, isFalse);
    });

    test('selectRoomById seleciona a sala correta do cinema ativo', () {
      final sala1 = Room(
        id: '1',
        nome: 'Sala 1',
        theaterId: '2159',
        rows: ['A'],
        colsDefault: 1,
        colsByRow: {'A': 1},
        spacingBetweenRows: {},
        aislesByRow: {},
        excecoes: {},
      );
      final sala2 = Room(
        id: '2',
        nome: 'Sala 2',
        theaterId: '2159',
        rows: ['A'],
        colsDefault: 1,
        colsByRow: {'A': 1},
        spacingBetweenRows: {},
        aislesByRow: {},
        excecoes: {},
      );

      controller.rooms.addAll([sala1, sala2]);

      controller.selectRoomById('1');
      expect(controller.selectRoom, isNotNull);
      expect(controller.selectRoom!.id, equals('1'));
      expect(controller.selectRoom!.nome, equals('Sala 1'));

      controller.selectRoomById('2');
      expect(controller.selectRoom!.id, equals('2'));
      expect(controller.selectRoom!.nome, equals('Sala 2'));
    });

    test('registerIssue adiciona chamado e atualiza estado de assento', () async {
      final seatA1 = Seat(row: 'A', number: 1);
      final seatB2 = Seat(row: 'B', number: 2);

      final sala1 = Room(
        id: '1',
        nome: 'Sala 1',
        theaterId: '2159',
        rows: ['A', 'B'],
        colsDefault: 2,
        colsByRow: {'A': 2, 'B': 2},
        spacingBetweenRows: {},
        aislesByRow: {},
        excecoes: {},
      );
      sala1.seats['A1'] = seatA1;
      sala1.seats['B2'] = seatB2;

      controller.rooms.add(sala1);
      controller.selectRoomById('1');

      final issueA1 = MaintenanceIssue(
        id: 'issue_a1',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'A1',
        problemType: 'Encosto Solto', // Bloqueante
        urgency: 'high',
        status: IssueStatus.active,
      );

      await controller.registerIssue(issueA1);

      expect(controller.activeIssues.length, equals(1));
      expect(controller.issues.length, equals(1));
      expect(seatA1.hasDefect, isTrue);
      expect(seatA1.hasBlockingDefect, isTrue); // Encosto Solto é bloqueante
      expect(seatB2.hasDefect, isFalse);

      final issueB2 = MaintenanceIssue(
        id: 'issue_b2',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'B2',
        problemType: 'Capa Assento Rasg.', // Não bloqueante
        urgency: 'medium',
        status: IssueStatus.active,
      );

      await controller.registerIssue(issueB2);
      expect(controller.activeIssues.length, equals(2));
      expect(seatB2.hasDefect, isTrue);
      expect(seatB2.hasBlockingDefect, isFalse);
    });

    test('resolveIssue move chamado de active para histórico e limpa defeito da poltrona', () async {
      final seatA1 = Seat(row: 'A', number: 1);
      final sala1 = Room(
        id: '1',
        nome: 'Sala 1',
        theaterId: '2159',
        rows: ['A'],
        colsDefault: 1,
        colsByRow: {'A': 1},
        spacingBetweenRows: {},
        aislesByRow: {},
        excecoes: {},
      );
      sala1.seats['A1'] = seatA1;
      controller.rooms.add(sala1);

      final issue = MaintenanceIssue(
        id: 'issue_resolve_test',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'A1',
        problemType: 'Assento Solto',
        urgency: 'high',
        status: IssueStatus.active,
      );
      await controller.registerIssue(issue);
      expect(seatA1.hasDefect, isTrue);

      await controller.resolveIssue(
        'issue_resolve_test',
        resolvedBy: 'Técnico Silva',
        partsUsed: ['1x Mola de Assento'],
      );

      expect(controller.activeIssues, isEmpty);
      expect(controller.historicalIssues.length, equals(1));
      expect(controller.historicalIssues.first.resolved, isTrue);
      expect(controller.historicalIssues.first.resolvedBy, equals('Técnico Silva'));
      expect(controller.historicalIssues.first.partsUsed, equals(['1x Mola de Assento']));
      expect(seatA1.hasDefect, isFalse);
      expect(seatA1.hasBlockingDefect, isFalse);
    });

    test('resolveIssuesBatch resolve múltiplos chamados em lote', () async {
      final seat1 = Seat(row: 'A', number: 1);
      final seat2 = Seat(row: 'A', number: 2);
      final sala = Room(
        id: '1',
        nome: 'Sala 1',
        theaterId: '2159',
        rows: ['A'],
        colsDefault: 2,
        colsByRow: {'A': 2},
        spacingBetweenRows: {},
        aislesByRow: {},
        excecoes: {},
      );
      sala.seats['A1'] = seat1;
      sala.seats['A2'] = seat2;
      controller.rooms.add(sala);

      final issue1 = MaintenanceIssue(
        id: 'batch_1',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'A1',
        problemType: 'Capa Assento Rasg.',
        urgency: 'low',
        status: IssueStatus.active,
      );
      final issue2 = MaintenanceIssue(
        id: 'batch_2',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'A2',
        problemType: 'PC-E',
        urgency: 'low',
        status: IssueStatus.active,
      );

      await controller.registerIssue(issue1);
      await controller.registerIssue(issue2);
      expect(controller.activeIssues.length, equals(2));

      await controller.resolveIssuesBatch(['batch_1', 'batch_2'], resolvedBy: 'Equipe Noturna');

      expect(controller.activeIssues, isEmpty);
      expect(controller.historicalIssues.length, equals(2));
      expect(seat1.hasDefect, isFalse);
      expect(seat2.hasDefect, isFalse);
    });

    test('assignIssue atualiza técnico responsável e transiciona status para inProgress', () async {
      final issue = MaintenanceIssue(
        id: 'assign_test',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'D4',
        problemType: 'S/Mola',
        urgency: 'medium',
        status: IssueStatus.active,
      );
      await controller.registerIssue(issue);

      await controller.assignIssue('assign_test', assignedTo: 'Carlos Silva');

      final updated = controller.activeIssues.firstWhere((i) => i.id == 'assign_test');
      expect(updated.assignedTo, equals('Carlos Silva'));
      expect(updated.assignedAt, isNotNull);
      expect(updated.status, equals(IssueStatus.inProgress));
      expect(updated.isInProgress, isTrue);
    });

    test('resetSession limpa todo o estado do controller', () async {
      final issue = MaintenanceIssue(
        id: 'reset_test',
        cinemaId: '2159',
        roomId: '1',
        seatId: 'E5',
        problemType: 'Outros',
        urgency: 'low',
        status: IssueStatus.active,
      );
      await controller.registerIssue(issue);
      expect(controller.issues, isNotEmpty);

      controller.resetSession();

      expect(controller.rooms, isEmpty);
      expect(controller.issues, isEmpty);
      expect(controller.activeIssues, isEmpty);
      expect(controller.historicalIssues, isEmpty);
      expect(controller.selectRoom, isNull);
    });

    test('addCustomProblemType adiciona tipo personalizado e atualiza bloqueio de poltrona', () async {
      await controller.addCustomProblemType(
        name: 'Reclinador Pneumático',
        category: 1,
        isBlocking: true,
        createdBy: 'Encarregado Teste',
      );

      expect(controller.customProblemTypes.length, equals(1));
      expect(controller.customProblemsForCategory(1).length, equals(1));
      expect(
        MaintenanceIssue.isBlockingProblem('Reclinador Pneumático'),
        isTrue,
      );

      final id = controller.customProblemTypes.first.id;
      await controller.removeCustomProblemType(id);
      expect(controller.customProblemTypes, isEmpty);
      expect(
        MaintenanceIssue.isBlockingProblem('Reclinador Pneumático'),
        isFalse,
      );
    });
  });
}
