import 'checklist_question.dart';

/// Пункт шаблона чек-листа.
class TemplateItem {
  TemplateItem({
    required this.id,
    required this.question,
    required this.orderIndex,
    this.category,
    this.flags,
    this.normativeRefs = const [],
    this.timeEstimate,
  });

  final String id;
  final String question;
  final int orderIndex;
  final String? category;
  final ItemFlags? flags;
  final List<NormativeRef> normativeRefs;
  final TimeEstimate? timeEstimate;

  factory TemplateItem.fromJson(Map<String, dynamic> json) => TemplateItem(
        id: json['id'].toString(),
        question: (json['question'] ?? '').toString(),
        orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
        category: json['category']?.toString(),
        flags: json['flags'] is Map
            ? ItemFlags.fromJson(Map<String, dynamic>.from(json['flags'] as Map))
            : null,
        normativeRefs: (json['normative_refs'] as List?)
                ?.map((e) =>
                    NormativeRef.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
        timeEstimate: json['time_estimate'] is Map
            ? TimeEstimate.fromJson(
                Map<String, dynamic>.from(json['time_estimate'] as Map))
            : null,
      );
}

/// Раздел шаблона чек-листа.
class TemplateSection {
  TemplateSection({
    required this.id,
    required this.name,
    required this.orderIndex,
    this.description,
    this.items = const [],
  });

  final String id;
  final String name;
  final int orderIndex;
  final String? description;
  final List<TemplateItem> items;

  factory TemplateSection.fromJson(Map<String, dynamic> json) => TemplateSection(
        id: json['id'].toString(),
        name: (json['name'] ?? '').toString(),
        orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
        description: json['description']?.toString(),
        items: (json['items'] as List?)
                ?.map((e) =>
                    TemplateItem.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}

/// Шаблон чек-листа целиком.
class ChecklistTemplate {
  ChecklistTemplate({
    required this.id,
    required this.name,
    required this.typeCode,
    this.version = 1,
    this.isActive = true,
    this.enterpriseId,
    this.serverUpdatedAt,
    this.sections = const [],
    this.dependencies = const [],
  });

  final String id;
  final String name;
  final String typeCode;
  final int version;
  final bool isActive;
  final String? enterpriseId;
  final DateTime? serverUpdatedAt;
  final List<TemplateSection> sections;
  final List<ChecklistDependency> dependencies;

  factory ChecklistTemplate.fromJson(Map<String, dynamic> json) =>
      ChecklistTemplate(
        id: json['id'].toString(),
        name: (json['name'] ?? '').toString(),
        typeCode: (json['type_code'] ?? json['type'] ?? '').toString(),
        version: (json['version'] as num?)?.toInt() ?? 1,
        isActive: json['is_active'] as bool? ?? true,
        enterpriseId: json['enterprise_id']?.toString(),
        serverUpdatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'].toString())
            : null,
        sections: (json['sections'] as List?)
                ?.map((e) =>
                    TemplateSection.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
        dependencies: (json['dependencies'] as List?)
                ?.map((e) => ChecklistDependency.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}
