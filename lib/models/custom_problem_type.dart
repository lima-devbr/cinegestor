/// Tipo de defeito personalizado cadastrado pela liderança/manutenção de uma unidade.
class CustomProblemType {
  final String id;
  final String cinemaId;
  final String name;
  final int category; // 0: Estofamento, 1: Mecânica, 2: Outros
  final bool isBlocking;
  final String? createdBy;

  const CustomProblemType({
    required this.id,
    required this.cinemaId,
    required this.name,
    required this.category,
    this.isBlocking = false,
    this.createdBy,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cinemaId': cinemaId,
      'name': name,
      'category': category,
      'isBlocking': isBlocking,
      'createdBy': createdBy,
    };
  }

  factory CustomProblemType.fromJson(Map<String, dynamic> json) {
    return CustomProblemType(
      id: (json['id'] ?? '').toString(),
      cinemaId: (json['cinemaId'] ?? '2159').toString(),
      name: (json['name'] ?? '').toString().trim(),
      category: json['category'] is int ? (json['category'] as int).clamp(0, 2) : 2,
      isBlocking: json['isBlocking'] == true,
      createdBy: json['createdBy']?.toString(),
    );
  }
}
