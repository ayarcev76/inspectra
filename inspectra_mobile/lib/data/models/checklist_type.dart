/// Тип чек-листа (редактируемая сущность backend).
class ChecklistType {
  ChecklistType({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    this.isActive = true,
  });

  final String id;
  final String code;
  final String name;
  final String? description;
  final bool isActive;

  factory ChecklistType.fromJson(Map<String, dynamic> json) => ChecklistType(
        id: json['id'].toString(),
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        description: json['description']?.toString(),
        isActive: json['is_active'] as bool? ?? true,
      );
}
