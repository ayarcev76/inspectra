/// Организация (верхний уровень иерархии доступа).
class Organization {
  Organization({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  final String id;
  final String name;
  final bool isActive;

  factory Organization.fromJson(Map<String, dynamic> json) => Organization(
        id: json['id'].toString(),
        name: (json['name'] ?? '').toString(),
        isActive: json['is_active'] as bool? ?? true,
      );
}

/// Предприятие внутри организации.
class Enterprise {
  Enterprise({
    required this.id,
    required this.name,
    this.address,
    this.isActive = true,
    this.organizationId,
  });

  final String id;
  final String name;
  final String? address;
  final bool isActive;
  final String? organizationId;

  factory Enterprise.fromJson(Map<String, dynamic> json) => Enterprise(
        id: json['id'].toString(),
        name: (json['name'] ?? '').toString(),
        address: json['address']?.toString(),
        isActive: json['is_active'] as bool? ?? true,
        organizationId: json['organization_id']?.toString(),
      );
}

/// Подрядная организация, выполняющая работы на объекте.
class ContractorOrganization {
  ContractorOrganization({
    required this.id,
    required this.name,
    this.address,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String? address;
  final bool isActive;

  factory ContractorOrganization.fromJson(Map<String, dynamic> json) =>
      ContractorOrganization(
        id: json['id'].toString(),
        name: (json['name'] ?? '').toString(),
        address: json['address']?.toString(),
        isActive: json['is_active'] as bool? ?? true,
      );
}

/// Подразделение (цех/участок) внутри предприятия.
class SubDepartment {
  SubDepartment({
    required this.id,
    required this.name,
    required this.enterpriseId,
    this.parentId,
    this.orderIndex = 0,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String enterpriseId;
  final String? parentId;
  final int orderIndex;
  final bool isActive;

  factory SubDepartment.fromJson(Map<String, dynamic> json) => SubDepartment(
        id: json['id'].toString(),
        name: (json['name'] ?? '').toString(),
        enterpriseId: (json['enterprise_id'] ?? '').toString(),
        parentId: json['parent_id']?.toString(),
        orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
        isActive: json['is_active'] as bool? ?? true,
      );
}
