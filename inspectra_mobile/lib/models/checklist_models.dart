class ChecklistItem {
  final String id;
  final String sectionId;
  final String question;
  final int orderIndex;
  final String? category;
  final bool? stopWork;
  final bool? grossViolation;
  final bool? photoRequiredYes;
  final bool? photoRequiredNo;
  final bool? allowNa;
  final int? estimatedSeconds;
  final double? weight;

  ChecklistItem({
    required this.id,
    required this.sectionId,
    required this.question,
    required this.orderIndex,
    this.category,
    this.stopWork,
    this.grossViolation,
    this.photoRequiredYes,
    this.photoRequiredNo,
    this.allowNa,
    this.estimatedSeconds,
    this.weight,
  });

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    final flags = json['flags'];
    final timeEstimate = json['time_estimate'];
    
    return ChecklistItem(
      id: json['id'] ?? '',
      sectionId: json['section_id'] ?? '',
      question: json['question'] ?? '',
      orderIndex: json['order_index'] ?? 0,
      category: json['category'],
      stopWork: flags?['stop_work'],
      grossViolation: flags?['gross_violation'],
      photoRequiredYes: flags?['photo_required_yes'],
      photoRequiredNo: flags?['photo_required_no'],
      allowNa: flags?['allow_na'],
      estimatedSeconds: timeEstimate?['estimated_seconds'],
      weight: timeEstimate?['weight'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'section_id': sectionId,
      'question': question,
      'order_index': orderIndex,
      'category': category,
    };
  }
}

class ChecklistSection {
  final String id;
  final String checklistId;
  final String name;
  final int orderIndex;
  final String? description;
  final List<ChecklistItem> items;

  ChecklistSection({
    required this.id,
    required this.checklistId,
    required this.name,
    required this.orderIndex,
    this.description,
    this.items = const [],
  });

  factory ChecklistSection.fromJson(Map<String, dynamic> json) {
    return ChecklistSection(
      id: json['id'] ?? '',
      checklistId: json['checklist_id'] ?? '',
      name: json['name'] ?? '',
      orderIndex: json['order_index'] ?? 0,
      description: json['description'],
      items: (json['items'] as List?)
          ?.map((i) => ChecklistItem.fromJson(i))
          .toList() ?? [],
    );
  }
}

class Checklist {
  final String id;
  final String name;
  final String type;
  final int version;
  final bool isActive;
  final DateTime createdAt;
  final List<ChecklistSection> sections;

  Checklist({
    required this.id,
    required this.name,
    required this.type,
    required this.version,
    required this.isActive,
    required this.createdAt,
    this.sections = const [],
  });

  factory Checklist.fromJson(Map<String, dynamic> json) {
    return Checklist(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      version: json['version'] ?? 1,
      isActive: json['is_active'] ?? true,
      createdAt: DateTime.parse(json['created_at']),
      sections: (json['sections'] as List?)
          ?.map((s) => ChecklistSection.fromJson(s))
          .toList() ?? [],
    );
  }
}

// Item answer status
enum AnswerStatus {
  pass('pass'),
  fail('fail'),
  na('na');

  final String value;
  const AnswerStatus(this.value);
}

class ItemAnswer {
  final String checklistItemId;
  final AnswerStatus status;
  final String? naSubtype;
  final String? comment;

  ItemAnswer({
    required this.checklistItemId,
    required this.status,
    this.naSubtype,
    this.comment,
  });

  Map<String, dynamic> toJson() {
    return {
      'checklist_item_id': checklistItemId,
      'status': status.value,
      if (naSubtype != null) 'na_subtype': naSubtype,
      if (comment != null) 'comment': comment,
    };
  }
}
