import 'cinema_sector.dart';

enum IssueDomain {
  seat('💺', 'Poltronas'),
  lighting('💡', 'Iluminação'),
  climate('❄️', 'Climatização'),
  audioVideo('🔊', 'Som / Imagem'),
  cleaning('🧹', 'Limpeza'),
  building('🏢', 'Predial / Outros');

  final String emoji;
  final String label;
  const IssueDomain(this.emoji, this.label);
}

enum IssueStatus {
  staging, // Pendente de aprovação pela operação
  rejected, // Rejeitada na triagem
  active, // Aprovada / em aberto
  inProgress, // Em andamento / sendo atendida pelo técnico
  resolved, // Finalizada
}

extension IssueStatusExtension on IssueStatus {
  String get displayName {
    switch (this) {
      case IssueStatus.staging:
        return 'Em Triagem';
      case IssueStatus.rejected:
        return 'Rejeitada';
      case IssueStatus.active:
        return 'Em Aberto';
      case IssueStatus.inProgress:
        return 'Em Andamento';
      case IssueStatus.resolved:
        return 'Resolvida';
    }
  }
}

class MaintenanceIssue {
  static const List<String> standardProblemTypes = [
    'Capa de Assento Rasgada',
    'Capa de Encosto Rasgada',
    'Arremate Solto',
    'Porta-Copo Esquerdo',
    'Porta-Copo Direito',
    'Poltrona sem Número',
    'Encosto Solto',
    'Assento Solto',
    'Sem Mola',
    'Outros',
  ];

  /// Padroniza nomes antigos e atuais para a lista oficial de defeitos
  static String normalizeProblemType(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains(':')) {
      final prefix = trimmed.split(':').first.trim();
      if (prefix.isNotEmpty && prefix.length <= 40) {
        return normalizeProblemType(prefix);
      }
    }
    final lower = trimmed.toLowerCase();
    if (lower == 'trocar capa assento' ||
        lower == 'capa assento rasg.' ||
        lower == 'capa de assento rasgada' ||
        lower == 'capa rasgada') {
      return 'Capa de Assento Rasgada';
    }
    if (lower == 'trocar capa encosto' ||
        lower == 'capa encosto rasg.' ||
        lower == 'capa de encosto rasgada') {
      return 'Capa de Encosto Rasgada';
    }
    if (lower == 'sem número' ||
        lower == 'sem numero' ||
        lower == 'poltrona sem número' ||
        lower == 'poltrona sem numero' ||
        lower == 'poltrona s/ número' ||
        lower == 'poltrona s/ numero') {
      return 'Poltrona sem Número';
    }
    if (lower == 'trocar mola' ||
        lower == 's/mola' ||
        lower == 'sem mola') {
      return 'Sem Mola';
    }
    if (lower == 'encosto solto') {
      return 'Encosto Solto';
    }
    if (lower == 'assento solto') {
      return 'Assento Solto';
    }
    if (lower == 'arremate solto') {
      return 'Arremate Solto';
    }
    if (lower == 'pc-e' || lower == 'porta-copo esquerdo' || lower == 'porta copo esquerdo') {
      return 'Porta-Copo Esquerdo';
    }
    if (lower == 'pc-d' || lower == 'porta-copo direito' || lower == 'porta copo direito') {
      return 'Porta-Copo Direito';
    }
    if (lower == 'outro' || lower == 'outros') {
      return 'Outros';
    }
    return trimmed;
  }

  static final Set<String> _customBlockingNames = <String>{};

  static void setCustomBlockingProblems(Iterable<String> names) {
    _customBlockingNames
      ..clear()
      ..addAll(names.map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty));
  }

  /// Retorna true apenas se o defeito inviabiliza/interdita a poltrona para o cliente
  /// (Encosto Solto, Assento Solto ou tipos personalizados marcados como bloqueantes).
  static bool isBlockingProblem(String raw) {
    final normalized = normalizeProblemType(raw);
    if (normalized == 'Encosto Solto' || normalized == 'Assento Solto') {
      return true;
    }
    return _customBlockingNames.contains(normalized.toLowerCase());
  }

  final String id;
  final String cinemaId;
  final String roomId;
  final String seatId;
  final String problemType;
  final String urgency;
  final String? notes;
  final DateTime dateTime;
  final String? reportedBy; // Nome ou email de quem criou
  final String? reportedRole; // Papel de quem criou
  final String? beforePhotoBase64; // Foto de evidência na abertura
  IssueStatus status;
  DateTime? resolvedAt;
  String? resolvedBy;
  String? afterPhotoBase64; // Foto de evidência na conclusão
  String? rejectionReason;
  String? assignedTo; // Responsável / técnico atribuído à OS
  DateTime? assignedAt; // Data/hora da atribuição ou início
  List<String> partsUsed; // Peças e insumos utilizados na resolução

  MaintenanceIssue({
    String? id,
    this.cinemaId = '2159',
    required this.roomId,
    required this.seatId,
    required this.problemType,
    required this.urgency,
    this.notes,
    DateTime? dateTime,
    this.reportedBy,
    this.reportedRole,
    this.beforePhotoBase64,
    this.status = IssueStatus.active,
    this.resolvedAt,
    this.resolvedBy,
    this.afterPhotoBase64,
    this.rejectionReason,
    this.assignedTo,
    this.assignedAt,
    List<String>? partsUsed,
  })  : id = id ?? '${cinemaId}_${roomId}_${seatId}_${(dateTime ?? DateTime.now()).microsecondsSinceEpoch}',
        dateTime = dateTime ?? DateTime.now(),
        partsUsed = partsUsed ?? [];

  bool get resolved => status == IssueStatus.resolved;
  bool get isStaging => status == IssueStatus.staging;
  bool get isInProgress => status == IssueStatus.inProgress;
  bool get isOpen => status == IssueStatus.active;
  bool get isActive => status == IssueStatus.active || status == IssueStatus.inProgress;
  bool get isRejected => status == IssueStatus.rejected;

  /// True quando a demanda ativa interdita o assento (Encosto Solto / Assento Solto)
  bool get isBlockingSeat => isBlockingProblem(problemType);

  /// True se o chamado for aberto para uma área comum do cinema (fora das salas)
  bool get isCommonSector => roomId.startsWith('setor_');

  /// Domínio (grupo) do chamado. Fonte única de verdade para filtros e organização.
  IssueDomain get domain {
    if (seatId.startsWith('LED-') ||
        seatId.startsWith('ARAN-') ||
        seatId.startsWith('REF-') ||
        seatId == 'GERAL-ILUMINACAO') {
      return IssueDomain.lighting;
    }
    switch (seatId) {
      case 'GERAL-AR-COND':
        return IssueDomain.climate;
      case 'GERAL-SOM-TELA':
        return IssueDomain.audioVideo;
      case 'GERAL-LIMPEZA':
        return IssueDomain.cleaning;
    }
    if (seatId.startsWith('GERAL-') ||
        seatId == 'SALA' ||
        seatId.startsWith('INFRA-')) {
      return IssueDomain.building;
    }
    return isCommonSector ? IssueDomain.building : IssueDomain.seat;
  }

  bool get isLightingIssue => domain == IssueDomain.lighting;

  /// Qualquer chamado de infraestrutura (tudo que não é poltrona nem iluminação)
  bool get isGeneralIssue =>
      domain != IssueDomain.seat && domain != IssueDomain.lighting;

  bool get isSeatIssue => domain == IssueDomain.seat;

  String get _cleanGeneralLabel {
    switch (seatId) {
      case 'GERAL-AR-COND':
        return 'Ar-Condicionado';
      case 'GERAL-ILUMINACAO':
        return 'Iluminação Geral';
      case 'GERAL-CARPETE':
        return 'Piso / Carpete';
      case 'GERAL-PORTA':
        return 'Porta / Saída';
      case 'GERAL-SOM-TELA':
        return 'Som / Imagem';
      case 'GERAL-LIMPEZA':
        return 'Limpeza';
      case 'GERAL-SEGURANCA':
        return 'Segurança';
      case 'GERAL-OUTROS':
        return 'Outros';
    }
    final clean = seatId.replaceFirst('GERAL-', '').replaceAll('_', ' ');
    return clean.isNotEmpty ? clean : 'Geral da Sala';
  }

  String get targetCategoryLabel {
    if (isCommonSector) {
      final sector = CinemaSector.findById(roomId);
      return sector?.name ?? 'Área Comum / Geral';
    }
    return domain == IssueDomain.seat ? 'Poltrona' : domain.label;
  }

  String get targetDisplayLabel {
    if (isCommonSector) {
      final sector = CinemaSector.findById(roomId);
      final sectorName =
          sector?.name ?? roomId.replaceFirst('setor_', '').toUpperCase();
      if (seatId.startsWith('GERAL-')) {
        return '$sectorName • $_cleanGeneralLabel';
      }
      return sectorName;
    }
    if (seatId.startsWith('GERAL-')) return _cleanGeneralLabel;
    if (domain == IssueDomain.lighting) return seatId;
    if (domain != IssueDomain.seat) return _cleanGeneralLabel;
    return 'Poltrona $seatId';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cinemaId': cinemaId,
      'roomId': roomId,
      'seatId': seatId,
      'problemType': problemType,
      'urgency': urgency,
      'notes': notes,
      'dateTime': dateTime.toIso8601String(),
      'reportedBy': reportedBy,
      'reportedRole': reportedRole,
      'beforePhotoBase64': beforePhotoBase64,
      'status': status.name,
      'resolvedAt': resolvedAt?.toIso8601String(),
      'resolvedBy': resolvedBy,
      'afterPhotoBase64': afterPhotoBase64,
      'rejectionReason': rejectionReason,
      'assignedTo': assignedTo,
      'assignedAt': assignedAt?.toIso8601String(),
      'partsUsed': partsUsed,
    };
  }

  factory MaintenanceIssue.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.parse(json['dateTime']);
    
    // Compatibilidade com registros legados (que usavam bool resolved)
    IssueStatus parsedStatus;
    if (json.containsKey('status')) {
      final rawStatus = json['status'].toString();
      if (rawStatus == 'in_progress') {
        parsedStatus = IssueStatus.inProgress;
      } else {
        parsedStatus = IssueStatus.values.firstWhere(
          (s) => s.name == rawStatus,
          orElse: () => IssueStatus.active,
        );
      }
    } else {
      final wasResolved = json['resolved'] == true;
      parsedStatus = wasResolved ? IssueStatus.resolved : IssueStatus.active;
    }

    return MaintenanceIssue(
      id: json['id'] ?? '${json['cinemaId'] ?? "2159"}_${json['roomId']}_${json['seatId']}_${parsedDate.microsecondsSinceEpoch}',
      cinemaId: json['cinemaId'] ?? '2159',
      roomId: json['roomId'],
      seatId: json['seatId'],
      problemType: json['problemType'],
      urgency: json['urgency'],
      notes: json['notes'],
      dateTime: parsedDate,
      reportedBy: json['reportedBy'],
      reportedRole: json['reportedRole'],
      beforePhotoBase64: json['beforePhotoBase64'],
      status: parsedStatus,
      resolvedAt: json['resolvedAt'] != null ? DateTime.tryParse(json['resolvedAt']) : null,
      resolvedBy: json['resolvedBy'],
      afterPhotoBase64: json['afterPhotoBase64'],
      rejectionReason: json['rejectionReason'],
      assignedTo: json['assignedTo'],
      assignedAt: json['assignedAt'] != null ? DateTime.tryParse(json['assignedAt']) : null,
      partsUsed: json['partsUsed'] is List
          ? List<String>.from((json['partsUsed'] as List).map((e) => e.toString()))
          : [],
    );
  }
}
