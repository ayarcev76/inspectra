// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedOrganizationsTable extends CachedOrganizations
    with TableInfo<$CachedOrganizationsTable, CachedOrganization> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedOrganizationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, isActive, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_organizations';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedOrganization> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedOrganization map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedOrganization(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedOrganizationsTable createAlias(String alias) {
    return $CachedOrganizationsTable(attachedDatabase, alias);
  }
}

class CachedOrganization extends DataClass
    implements Insertable<CachedOrganization> {
  final String id;
  final String name;
  final bool isActive;
  final DateTime updatedAt;
  const CachedOrganization({
    required this.id,
    required this.name,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedOrganizationsCompanion toCompanion(bool nullToAbsent) {
    return CachedOrganizationsCompanion(
      id: Value(id),
      name: Value(name),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedOrganization.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedOrganization(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedOrganization copyWith({
    String? id,
    String? name,
    bool? isActive,
    DateTime? updatedAt,
  }) => CachedOrganization(
    id: id ?? this.id,
    name: name ?? this.name,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedOrganization copyWithCompanion(CachedOrganizationsCompanion data) {
    return CachedOrganization(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedOrganization(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, isActive, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedOrganization &&
          other.id == this.id &&
          other.name == this.name &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class CachedOrganizationsCompanion extends UpdateCompanion<CachedOrganization> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedOrganizationsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedOrganizationsCompanion.insert({
    required String id,
    required String name,
    this.isActive = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<CachedOrganization> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedOrganizationsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedOrganizationsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedOrganizationsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedEnterprisesTable extends CachedEnterprises
    with TableInfo<$CachedEnterprisesTable, CachedEnterprise> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedEnterprisesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _organizationIdMeta = const VerificationMeta(
    'organizationId',
  );
  @override
  late final GeneratedColumn<String> organizationId = GeneratedColumn<String>(
    'organization_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    address,
    organizationId,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_enterprises';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedEnterprise> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('organization_id')) {
      context.handle(
        _organizationIdMeta,
        organizationId.isAcceptableOrUnknown(
          data['organization_id']!,
          _organizationIdMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedEnterprise map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedEnterprise(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      organizationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}organization_id'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedEnterprisesTable createAlias(String alias) {
    return $CachedEnterprisesTable(attachedDatabase, alias);
  }
}

class CachedEnterprise extends DataClass
    implements Insertable<CachedEnterprise> {
  final String id;
  final String name;
  final String? address;
  final String? organizationId;
  final bool isActive;
  final DateTime updatedAt;
  const CachedEnterprise({
    required this.id,
    required this.name,
    this.address,
    this.organizationId,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || organizationId != null) {
      map['organization_id'] = Variable<String>(organizationId);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedEnterprisesCompanion toCompanion(bool nullToAbsent) {
    return CachedEnterprisesCompanion(
      id: Value(id),
      name: Value(name),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      organizationId: organizationId == null && nullToAbsent
          ? const Value.absent()
          : Value(organizationId),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedEnterprise.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedEnterprise(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String?>(json['address']),
      organizationId: serializer.fromJson<String?>(json['organizationId']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String?>(address),
      'organizationId': serializer.toJson<String?>(organizationId),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedEnterprise copyWith({
    String? id,
    String? name,
    Value<String?> address = const Value.absent(),
    Value<String?> organizationId = const Value.absent(),
    bool? isActive,
    DateTime? updatedAt,
  }) => CachedEnterprise(
    id: id ?? this.id,
    name: name ?? this.name,
    address: address.present ? address.value : this.address,
    organizationId: organizationId.present
        ? organizationId.value
        : this.organizationId,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedEnterprise copyWithCompanion(CachedEnterprisesCompanion data) {
    return CachedEnterprise(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      organizationId: data.organizationId.present
          ? data.organizationId.value
          : this.organizationId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedEnterprise(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('organizationId: $organizationId, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, address, organizationId, isActive, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedEnterprise &&
          other.id == this.id &&
          other.name == this.name &&
          other.address == this.address &&
          other.organizationId == this.organizationId &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class CachedEnterprisesCompanion extends UpdateCompanion<CachedEnterprise> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> address;
  final Value<String?> organizationId;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedEnterprisesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.organizationId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedEnterprisesCompanion.insert({
    required String id,
    required String name,
    this.address = const Value.absent(),
    this.organizationId = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<CachedEnterprise> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? address,
    Expression<String>? organizationId,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (organizationId != null) 'organization_id': organizationId,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedEnterprisesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? address,
    Value<String?>? organizationId,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedEnterprisesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      organizationId: organizationId ?? this.organizationId,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (organizationId.present) {
      map['organization_id'] = Variable<String>(organizationId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedEnterprisesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('organizationId: $organizationId, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedDepartmentsTable extends CachedDepartments
    with TableInfo<$CachedDepartmentsTable, CachedDepartment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedDepartmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enterpriseIdMeta = const VerificationMeta(
    'enterpriseId',
  );
  @override
  late final GeneratedColumn<String> enterpriseId = GeneratedColumn<String>(
    'enterprise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _orderIndexMeta = const VerificationMeta(
    'orderIndex',
  );
  @override
  late final GeneratedColumn<int> orderIndex = GeneratedColumn<int>(
    'order_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    enterpriseId,
    parentId,
    orderIndex,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_departments';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedDepartment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('enterprise_id')) {
      context.handle(
        _enterpriseIdMeta,
        enterpriseId.isAcceptableOrUnknown(
          data['enterprise_id']!,
          _enterpriseIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_enterpriseIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('order_index')) {
      context.handle(
        _orderIndexMeta,
        orderIndex.isAcceptableOrUnknown(data['order_index']!, _orderIndexMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedDepartment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedDepartment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      enterpriseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enterprise_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      orderIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_index'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedDepartmentsTable createAlias(String alias) {
    return $CachedDepartmentsTable(attachedDatabase, alias);
  }
}

class CachedDepartment extends DataClass
    implements Insertable<CachedDepartment> {
  final String id;
  final String name;
  final String enterpriseId;
  final String? parentId;
  final int orderIndex;
  final bool isActive;
  final DateTime updatedAt;
  const CachedDepartment({
    required this.id,
    required this.name,
    required this.enterpriseId,
    this.parentId,
    required this.orderIndex,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['enterprise_id'] = Variable<String>(enterpriseId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['order_index'] = Variable<int>(orderIndex);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedDepartmentsCompanion toCompanion(bool nullToAbsent) {
    return CachedDepartmentsCompanion(
      id: Value(id),
      name: Value(name),
      enterpriseId: Value(enterpriseId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      orderIndex: Value(orderIndex),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedDepartment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedDepartment(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      enterpriseId: serializer.fromJson<String>(json['enterpriseId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      orderIndex: serializer.fromJson<int>(json['orderIndex']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'enterpriseId': serializer.toJson<String>(enterpriseId),
      'parentId': serializer.toJson<String?>(parentId),
      'orderIndex': serializer.toJson<int>(orderIndex),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedDepartment copyWith({
    String? id,
    String? name,
    String? enterpriseId,
    Value<String?> parentId = const Value.absent(),
    int? orderIndex,
    bool? isActive,
    DateTime? updatedAt,
  }) => CachedDepartment(
    id: id ?? this.id,
    name: name ?? this.name,
    enterpriseId: enterpriseId ?? this.enterpriseId,
    parentId: parentId.present ? parentId.value : this.parentId,
    orderIndex: orderIndex ?? this.orderIndex,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedDepartment copyWithCompanion(CachedDepartmentsCompanion data) {
    return CachedDepartment(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      enterpriseId: data.enterpriseId.present
          ? data.enterpriseId.value
          : this.enterpriseId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      orderIndex: data.orderIndex.present
          ? data.orderIndex.value
          : this.orderIndex,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedDepartment(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('enterpriseId: $enterpriseId, ')
          ..write('parentId: $parentId, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    enterpriseId,
    parentId,
    orderIndex,
    isActive,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedDepartment &&
          other.id == this.id &&
          other.name == this.name &&
          other.enterpriseId == this.enterpriseId &&
          other.parentId == this.parentId &&
          other.orderIndex == this.orderIndex &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class CachedDepartmentsCompanion extends UpdateCompanion<CachedDepartment> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> enterpriseId;
  final Value<String?> parentId;
  final Value<int> orderIndex;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedDepartmentsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.enterpriseId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedDepartmentsCompanion.insert({
    required String id,
    required String name,
    required String enterpriseId,
    this.parentId = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       enterpriseId = Value(enterpriseId),
       updatedAt = Value(updatedAt);
  static Insertable<CachedDepartment> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? enterpriseId,
    Expression<String>? parentId,
    Expression<int>? orderIndex,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (enterpriseId != null) 'enterprise_id': enterpriseId,
      if (parentId != null) 'parent_id': parentId,
      if (orderIndex != null) 'order_index': orderIndex,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedDepartmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? enterpriseId,
    Value<String?>? parentId,
    Value<int>? orderIndex,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedDepartmentsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      enterpriseId: enterpriseId ?? this.enterpriseId,
      parentId: parentId ?? this.parentId,
      orderIndex: orderIndex ?? this.orderIndex,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (enterpriseId.present) {
      map['enterprise_id'] = Variable<String>(enterpriseId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (orderIndex.present) {
      map['order_index'] = Variable<int>(orderIndex.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedDepartmentsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('enterpriseId: $enterpriseId, ')
          ..write('parentId: $parentId, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedContractorsTable extends CachedContractors
    with TableInfo<$CachedContractorsTable, CachedContractor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedContractorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    address,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_contractors';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedContractor> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedContractor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedContractor(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedContractorsTable createAlias(String alias) {
    return $CachedContractorsTable(attachedDatabase, alias);
  }
}

class CachedContractor extends DataClass
    implements Insertable<CachedContractor> {
  final String id;
  final String name;
  final String? address;
  final bool isActive;
  final DateTime updatedAt;
  const CachedContractor({
    required this.id,
    required this.name,
    this.address,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedContractorsCompanion toCompanion(bool nullToAbsent) {
    return CachedContractorsCompanion(
      id: Value(id),
      name: Value(name),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedContractor.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedContractor(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String?>(json['address']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String?>(address),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedContractor copyWith({
    String? id,
    String? name,
    Value<String?> address = const Value.absent(),
    bool? isActive,
    DateTime? updatedAt,
  }) => CachedContractor(
    id: id ?? this.id,
    name: name ?? this.name,
    address: address.present ? address.value : this.address,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedContractor copyWithCompanion(CachedContractorsCompanion data) {
    return CachedContractor(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedContractor(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, address, isActive, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedContractor &&
          other.id == this.id &&
          other.name == this.name &&
          other.address == this.address &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class CachedContractorsCompanion extends UpdateCompanion<CachedContractor> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> address;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedContractorsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedContractorsCompanion.insert({
    required String id,
    required String name,
    this.address = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<CachedContractor> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? address,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedContractorsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? address,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedContractorsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedContractorsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedChecklistTypesTable extends CachedChecklistTypes
    with TableInfo<$CachedChecklistTypesTable, CachedChecklistType> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedChecklistTypesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    code,
    name,
    description,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_checklist_types';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedChecklistType> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedChecklistType map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedChecklistType(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedChecklistTypesTable createAlias(String alias) {
    return $CachedChecklistTypesTable(attachedDatabase, alias);
  }
}

class CachedChecklistType extends DataClass
    implements Insertable<CachedChecklistType> {
  final String id;
  final String code;
  final String name;
  final String? description;
  final bool isActive;
  final DateTime updatedAt;
  const CachedChecklistType({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedChecklistTypesCompanion toCompanion(bool nullToAbsent) {
    return CachedChecklistTypesCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedChecklistType.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedChecklistType(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedChecklistType copyWith({
    String? id,
    String? code,
    String? name,
    Value<String?> description = const Value.absent(),
    bool? isActive,
    DateTime? updatedAt,
  }) => CachedChecklistType(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedChecklistType copyWithCompanion(CachedChecklistTypesCompanion data) {
    return CachedChecklistType(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedChecklistType(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, code, name, description, isActive, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedChecklistType &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.description == this.description &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class CachedChecklistTypesCompanion
    extends UpdateCompanion<CachedChecklistType> {
  final Value<String> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String?> description;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedChecklistTypesCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedChecklistTypesCompanion.insert({
    required String id,
    required String code,
    required String name,
    this.description = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       code = Value(code),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<CachedChecklistType> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? description,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedChecklistTypesCompanion copyWith({
    Value<String>? id,
    Value<String>? code,
    Value<String>? name,
    Value<String?>? description,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedChecklistTypesCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedChecklistTypesCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedInspectionsTable extends CachedInspections
    with TableInfo<$CachedInspectionsTable, CachedInspection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedInspectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _inspectionNoMeta = const VerificationMeta(
    'inspectionNo',
  );
  @override
  late final GeneratedColumn<String> inspectionNo = GeneratedColumn<String>(
    'inspection_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enterpriseIdMeta = const VerificationMeta(
    'enterpriseId',
  );
  @override
  late final GeneratedColumn<String> enterpriseId = GeneratedColumn<String>(
    'enterprise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _departmentIdMeta = const VerificationMeta(
    'departmentId',
  );
  @override
  late final GeneratedColumn<String> departmentId = GeneratedColumn<String>(
    'department_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contractorOrganizationIdMeta =
      const VerificationMeta('contractorOrganizationId');
  @override
  late final GeneratedColumn<String> contractorOrganizationId =
      GeneratedColumn<String>(
        'contractor_organization_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _primaryInspectorIdMeta =
      const VerificationMeta('primaryInspectorId');
  @override
  late final GeneratedColumn<String> primaryInspectorId =
      GeneratedColumn<String>(
        'primary_inspector_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checklistTypesJsonMeta =
      const VerificationMeta('checklistTypesJson');
  @override
  late final GeneratedColumn<String> checklistTypesJson =
      GeneratedColumn<String>(
        'checklist_types_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _workPermitsJsonMeta = const VerificationMeta(
    'workPermitsJson',
  );
  @override
  late final GeneratedColumn<String> workPermitsJson = GeneratedColumn<String>(
    'work_permits_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _workplaceMeta = const VerificationMeta(
    'workplace',
  );
  @override
  late final GeneratedColumn<String> workplace = GeneratedColumn<String>(
    'workplace',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _violationsCountMeta = const VerificationMeta(
    'violationsCount',
  );
  @override
  late final GeneratedColumn<int> violationsCount = GeneratedColumn<int>(
    'violations_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('synced'),
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    inspectionNo,
    enterpriseId,
    departmentId,
    contractorOrganizationId,
    primaryInspectorId,
    status,
    checklistTypesJson,
    workPermitsJson,
    workplace,
    source,
    score,
    violationsCount,
    startedAt,
    completedAt,
    createdAt,
    syncState,
    serverUpdatedAt,
    isDeleted,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_inspections';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedInspection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('inspection_no')) {
      context.handle(
        _inspectionNoMeta,
        inspectionNo.isAcceptableOrUnknown(
          data['inspection_no']!,
          _inspectionNoMeta,
        ),
      );
    }
    if (data.containsKey('enterprise_id')) {
      context.handle(
        _enterpriseIdMeta,
        enterpriseId.isAcceptableOrUnknown(
          data['enterprise_id']!,
          _enterpriseIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_enterpriseIdMeta);
    }
    if (data.containsKey('department_id')) {
      context.handle(
        _departmentIdMeta,
        departmentId.isAcceptableOrUnknown(
          data['department_id']!,
          _departmentIdMeta,
        ),
      );
    }
    if (data.containsKey('contractor_organization_id')) {
      context.handle(
        _contractorOrganizationIdMeta,
        contractorOrganizationId.isAcceptableOrUnknown(
          data['contractor_organization_id']!,
          _contractorOrganizationIdMeta,
        ),
      );
    }
    if (data.containsKey('primary_inspector_id')) {
      context.handle(
        _primaryInspectorIdMeta,
        primaryInspectorId.isAcceptableOrUnknown(
          data['primary_inspector_id']!,
          _primaryInspectorIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_primaryInspectorIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('checklist_types_json')) {
      context.handle(
        _checklistTypesJsonMeta,
        checklistTypesJson.isAcceptableOrUnknown(
          data['checklist_types_json']!,
          _checklistTypesJsonMeta,
        ),
      );
    }
    if (data.containsKey('work_permits_json')) {
      context.handle(
        _workPermitsJsonMeta,
        workPermitsJson.isAcceptableOrUnknown(
          data['work_permits_json']!,
          _workPermitsJsonMeta,
        ),
      );
    }
    if (data.containsKey('workplace')) {
      context.handle(
        _workplaceMeta,
        workplace.isAcceptableOrUnknown(data['workplace']!, _workplaceMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    }
    if (data.containsKey('violations_count')) {
      context.handle(
        _violationsCountMeta,
        violationsCount.isAcceptableOrUnknown(
          data['violations_count']!,
          _violationsCountMeta,
        ),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedInspection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedInspection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      inspectionNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inspection_no'],
      ),
      enterpriseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enterprise_id'],
      )!,
      departmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department_id'],
      ),
      contractorOrganizationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contractor_organization_id'],
      ),
      primaryInspectorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_inspector_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      checklistTypesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checklist_types_json'],
      )!,
      workPermitsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_permits_json'],
      )!,
      workplace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workplace'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      ),
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      ),
      violationsCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}violations_count'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedInspectionsTable createAlias(String alias) {
    return $CachedInspectionsTable(attachedDatabase, alias);
  }
}

class CachedInspection extends DataClass
    implements Insertable<CachedInspection> {
  final String id;

  /// Владелец локальной записи (ID пользователя) — изоляция данных.
  final String userId;
  final String? inspectionNo;
  final String enterpriseId;
  final String? departmentId;

  /// Подрядная организация, выполняющая работы (NULL — без подрядчика).
  final String? contractorOrganizationId;
  final String primaryInspectorId;
  final String status;
  final String checklistTypesJson;
  final String workPermitsJson;
  final String? workplace;
  final String? source;
  final int? score;
  final int? violationsCount;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? createdAt;

  /// `synced` — подтверждена сервером, `local` — создана офлайн и ждёт отправки.
  final String syncState;
  final DateTime? serverUpdatedAt;
  final bool isDeleted;
  final DateTime updatedAt;
  const CachedInspection({
    required this.id,
    required this.userId,
    this.inspectionNo,
    required this.enterpriseId,
    this.departmentId,
    this.contractorOrganizationId,
    required this.primaryInspectorId,
    required this.status,
    required this.checklistTypesJson,
    required this.workPermitsJson,
    this.workplace,
    this.source,
    this.score,
    this.violationsCount,
    this.startedAt,
    this.completedAt,
    this.createdAt,
    required this.syncState,
    this.serverUpdatedAt,
    required this.isDeleted,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || inspectionNo != null) {
      map['inspection_no'] = Variable<String>(inspectionNo);
    }
    map['enterprise_id'] = Variable<String>(enterpriseId);
    if (!nullToAbsent || departmentId != null) {
      map['department_id'] = Variable<String>(departmentId);
    }
    if (!nullToAbsent || contractorOrganizationId != null) {
      map['contractor_organization_id'] = Variable<String>(
        contractorOrganizationId,
      );
    }
    map['primary_inspector_id'] = Variable<String>(primaryInspectorId);
    map['status'] = Variable<String>(status);
    map['checklist_types_json'] = Variable<String>(checklistTypesJson);
    map['work_permits_json'] = Variable<String>(workPermitsJson);
    if (!nullToAbsent || workplace != null) {
      map['workplace'] = Variable<String>(workplace);
    }
    if (!nullToAbsent || source != null) {
      map['source'] = Variable<String>(source);
    }
    if (!nullToAbsent || score != null) {
      map['score'] = Variable<int>(score);
    }
    if (!nullToAbsent || violationsCount != null) {
      map['violations_count'] = Variable<int>(violationsCount);
    }
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<DateTime>(startedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    map['sync_state'] = Variable<String>(syncState);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedInspectionsCompanion toCompanion(bool nullToAbsent) {
    return CachedInspectionsCompanion(
      id: Value(id),
      userId: Value(userId),
      inspectionNo: inspectionNo == null && nullToAbsent
          ? const Value.absent()
          : Value(inspectionNo),
      enterpriseId: Value(enterpriseId),
      departmentId: departmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(departmentId),
      contractorOrganizationId: contractorOrganizationId == null && nullToAbsent
          ? const Value.absent()
          : Value(contractorOrganizationId),
      primaryInspectorId: Value(primaryInspectorId),
      status: Value(status),
      checklistTypesJson: Value(checklistTypesJson),
      workPermitsJson: Value(workPermitsJson),
      workplace: workplace == null && nullToAbsent
          ? const Value.absent()
          : Value(workplace),
      source: source == null && nullToAbsent
          ? const Value.absent()
          : Value(source),
      score: score == null && nullToAbsent
          ? const Value.absent()
          : Value(score),
      violationsCount: violationsCount == null && nullToAbsent
          ? const Value.absent()
          : Value(violationsCount),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      syncState: Value(syncState),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedInspection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedInspection(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      inspectionNo: serializer.fromJson<String?>(json['inspectionNo']),
      enterpriseId: serializer.fromJson<String>(json['enterpriseId']),
      departmentId: serializer.fromJson<String?>(json['departmentId']),
      contractorOrganizationId: serializer.fromJson<String?>(
        json['contractorOrganizationId'],
      ),
      primaryInspectorId: serializer.fromJson<String>(
        json['primaryInspectorId'],
      ),
      status: serializer.fromJson<String>(json['status']),
      checklistTypesJson: serializer.fromJson<String>(
        json['checklistTypesJson'],
      ),
      workPermitsJson: serializer.fromJson<String>(json['workPermitsJson']),
      workplace: serializer.fromJson<String?>(json['workplace']),
      source: serializer.fromJson<String?>(json['source']),
      score: serializer.fromJson<int?>(json['score']),
      violationsCount: serializer.fromJson<int?>(json['violationsCount']),
      startedAt: serializer.fromJson<DateTime?>(json['startedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'inspectionNo': serializer.toJson<String?>(inspectionNo),
      'enterpriseId': serializer.toJson<String>(enterpriseId),
      'departmentId': serializer.toJson<String?>(departmentId),
      'contractorOrganizationId': serializer.toJson<String?>(
        contractorOrganizationId,
      ),
      'primaryInspectorId': serializer.toJson<String>(primaryInspectorId),
      'status': serializer.toJson<String>(status),
      'checklistTypesJson': serializer.toJson<String>(checklistTypesJson),
      'workPermitsJson': serializer.toJson<String>(workPermitsJson),
      'workplace': serializer.toJson<String?>(workplace),
      'source': serializer.toJson<String?>(source),
      'score': serializer.toJson<int?>(score),
      'violationsCount': serializer.toJson<int?>(violationsCount),
      'startedAt': serializer.toJson<DateTime?>(startedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'syncState': serializer.toJson<String>(syncState),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedInspection copyWith({
    String? id,
    String? userId,
    Value<String?> inspectionNo = const Value.absent(),
    String? enterpriseId,
    Value<String?> departmentId = const Value.absent(),
    Value<String?> contractorOrganizationId = const Value.absent(),
    String? primaryInspectorId,
    String? status,
    String? checklistTypesJson,
    String? workPermitsJson,
    Value<String?> workplace = const Value.absent(),
    Value<String?> source = const Value.absent(),
    Value<int?> score = const Value.absent(),
    Value<int?> violationsCount = const Value.absent(),
    Value<DateTime?> startedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    Value<DateTime?> createdAt = const Value.absent(),
    String? syncState,
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    bool? isDeleted,
    DateTime? updatedAt,
  }) => CachedInspection(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    inspectionNo: inspectionNo.present ? inspectionNo.value : this.inspectionNo,
    enterpriseId: enterpriseId ?? this.enterpriseId,
    departmentId: departmentId.present ? departmentId.value : this.departmentId,
    contractorOrganizationId: contractorOrganizationId.present
        ? contractorOrganizationId.value
        : this.contractorOrganizationId,
    primaryInspectorId: primaryInspectorId ?? this.primaryInspectorId,
    status: status ?? this.status,
    checklistTypesJson: checklistTypesJson ?? this.checklistTypesJson,
    workPermitsJson: workPermitsJson ?? this.workPermitsJson,
    workplace: workplace.present ? workplace.value : this.workplace,
    source: source.present ? source.value : this.source,
    score: score.present ? score.value : this.score,
    violationsCount: violationsCount.present
        ? violationsCount.value
        : this.violationsCount,
    startedAt: startedAt.present ? startedAt.value : this.startedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    syncState: syncState ?? this.syncState,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    isDeleted: isDeleted ?? this.isDeleted,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedInspection copyWithCompanion(CachedInspectionsCompanion data) {
    return CachedInspection(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      inspectionNo: data.inspectionNo.present
          ? data.inspectionNo.value
          : this.inspectionNo,
      enterpriseId: data.enterpriseId.present
          ? data.enterpriseId.value
          : this.enterpriseId,
      departmentId: data.departmentId.present
          ? data.departmentId.value
          : this.departmentId,
      contractorOrganizationId: data.contractorOrganizationId.present
          ? data.contractorOrganizationId.value
          : this.contractorOrganizationId,
      primaryInspectorId: data.primaryInspectorId.present
          ? data.primaryInspectorId.value
          : this.primaryInspectorId,
      status: data.status.present ? data.status.value : this.status,
      checklistTypesJson: data.checklistTypesJson.present
          ? data.checklistTypesJson.value
          : this.checklistTypesJson,
      workPermitsJson: data.workPermitsJson.present
          ? data.workPermitsJson.value
          : this.workPermitsJson,
      workplace: data.workplace.present ? data.workplace.value : this.workplace,
      source: data.source.present ? data.source.value : this.source,
      score: data.score.present ? data.score.value : this.score,
      violationsCount: data.violationsCount.present
          ? data.violationsCount.value
          : this.violationsCount,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedInspection(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('inspectionNo: $inspectionNo, ')
          ..write('enterpriseId: $enterpriseId, ')
          ..write('departmentId: $departmentId, ')
          ..write('contractorOrganizationId: $contractorOrganizationId, ')
          ..write('primaryInspectorId: $primaryInspectorId, ')
          ..write('status: $status, ')
          ..write('checklistTypesJson: $checklistTypesJson, ')
          ..write('workPermitsJson: $workPermitsJson, ')
          ..write('workplace: $workplace, ')
          ..write('source: $source, ')
          ..write('score: $score, ')
          ..write('violationsCount: $violationsCount, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncState: $syncState, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    userId,
    inspectionNo,
    enterpriseId,
    departmentId,
    contractorOrganizationId,
    primaryInspectorId,
    status,
    checklistTypesJson,
    workPermitsJson,
    workplace,
    source,
    score,
    violationsCount,
    startedAt,
    completedAt,
    createdAt,
    syncState,
    serverUpdatedAt,
    isDeleted,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedInspection &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.inspectionNo == this.inspectionNo &&
          other.enterpriseId == this.enterpriseId &&
          other.departmentId == this.departmentId &&
          other.contractorOrganizationId == this.contractorOrganizationId &&
          other.primaryInspectorId == this.primaryInspectorId &&
          other.status == this.status &&
          other.checklistTypesJson == this.checklistTypesJson &&
          other.workPermitsJson == this.workPermitsJson &&
          other.workplace == this.workplace &&
          other.source == this.source &&
          other.score == this.score &&
          other.violationsCount == this.violationsCount &&
          other.startedAt == this.startedAt &&
          other.completedAt == this.completedAt &&
          other.createdAt == this.createdAt &&
          other.syncState == this.syncState &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt);
}

class CachedInspectionsCompanion extends UpdateCompanion<CachedInspection> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String?> inspectionNo;
  final Value<String> enterpriseId;
  final Value<String?> departmentId;
  final Value<String?> contractorOrganizationId;
  final Value<String> primaryInspectorId;
  final Value<String> status;
  final Value<String> checklistTypesJson;
  final Value<String> workPermitsJson;
  final Value<String?> workplace;
  final Value<String?> source;
  final Value<int?> score;
  final Value<int?> violationsCount;
  final Value<DateTime?> startedAt;
  final Value<DateTime?> completedAt;
  final Value<DateTime?> createdAt;
  final Value<String> syncState;
  final Value<DateTime?> serverUpdatedAt;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedInspectionsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.inspectionNo = const Value.absent(),
    this.enterpriseId = const Value.absent(),
    this.departmentId = const Value.absent(),
    this.contractorOrganizationId = const Value.absent(),
    this.primaryInspectorId = const Value.absent(),
    this.status = const Value.absent(),
    this.checklistTypesJson = const Value.absent(),
    this.workPermitsJson = const Value.absent(),
    this.workplace = const Value.absent(),
    this.source = const Value.absent(),
    this.score = const Value.absent(),
    this.violationsCount = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedInspectionsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    this.inspectionNo = const Value.absent(),
    required String enterpriseId,
    this.departmentId = const Value.absent(),
    this.contractorOrganizationId = const Value.absent(),
    required String primaryInspectorId,
    required String status,
    this.checklistTypesJson = const Value.absent(),
    this.workPermitsJson = const Value.absent(),
    this.workplace = const Value.absent(),
    this.source = const Value.absent(),
    this.score = const Value.absent(),
    this.violationsCount = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       enterpriseId = Value(enterpriseId),
       primaryInspectorId = Value(primaryInspectorId),
       status = Value(status),
       updatedAt = Value(updatedAt);
  static Insertable<CachedInspection> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? inspectionNo,
    Expression<String>? enterpriseId,
    Expression<String>? departmentId,
    Expression<String>? contractorOrganizationId,
    Expression<String>? primaryInspectorId,
    Expression<String>? status,
    Expression<String>? checklistTypesJson,
    Expression<String>? workPermitsJson,
    Expression<String>? workplace,
    Expression<String>? source,
    Expression<int>? score,
    Expression<int>? violationsCount,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? createdAt,
    Expression<String>? syncState,
    Expression<DateTime>? serverUpdatedAt,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (inspectionNo != null) 'inspection_no': inspectionNo,
      if (enterpriseId != null) 'enterprise_id': enterpriseId,
      if (departmentId != null) 'department_id': departmentId,
      if (contractorOrganizationId != null)
        'contractor_organization_id': contractorOrganizationId,
      if (primaryInspectorId != null)
        'primary_inspector_id': primaryInspectorId,
      if (status != null) 'status': status,
      if (checklistTypesJson != null)
        'checklist_types_json': checklistTypesJson,
      if (workPermitsJson != null) 'work_permits_json': workPermitsJson,
      if (workplace != null) 'workplace': workplace,
      if (source != null) 'source': source,
      if (score != null) 'score': score,
      if (violationsCount != null) 'violations_count': violationsCount,
      if (startedAt != null) 'started_at': startedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (syncState != null) 'sync_state': syncState,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedInspectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String?>? inspectionNo,
    Value<String>? enterpriseId,
    Value<String?>? departmentId,
    Value<String?>? contractorOrganizationId,
    Value<String>? primaryInspectorId,
    Value<String>? status,
    Value<String>? checklistTypesJson,
    Value<String>? workPermitsJson,
    Value<String?>? workplace,
    Value<String?>? source,
    Value<int?>? score,
    Value<int?>? violationsCount,
    Value<DateTime?>? startedAt,
    Value<DateTime?>? completedAt,
    Value<DateTime?>? createdAt,
    Value<String>? syncState,
    Value<DateTime?>? serverUpdatedAt,
    Value<bool>? isDeleted,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedInspectionsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      inspectionNo: inspectionNo ?? this.inspectionNo,
      enterpriseId: enterpriseId ?? this.enterpriseId,
      departmentId: departmentId ?? this.departmentId,
      contractorOrganizationId:
          contractorOrganizationId ?? this.contractorOrganizationId,
      primaryInspectorId: primaryInspectorId ?? this.primaryInspectorId,
      status: status ?? this.status,
      checklistTypesJson: checklistTypesJson ?? this.checklistTypesJson,
      workPermitsJson: workPermitsJson ?? this.workPermitsJson,
      workplace: workplace ?? this.workplace,
      source: source ?? this.source,
      score: score ?? this.score,
      violationsCount: violationsCount ?? this.violationsCount,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
      syncState: syncState ?? this.syncState,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (inspectionNo.present) {
      map['inspection_no'] = Variable<String>(inspectionNo.value);
    }
    if (enterpriseId.present) {
      map['enterprise_id'] = Variable<String>(enterpriseId.value);
    }
    if (departmentId.present) {
      map['department_id'] = Variable<String>(departmentId.value);
    }
    if (contractorOrganizationId.present) {
      map['contractor_organization_id'] = Variable<String>(
        contractorOrganizationId.value,
      );
    }
    if (primaryInspectorId.present) {
      map['primary_inspector_id'] = Variable<String>(primaryInspectorId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (checklistTypesJson.present) {
      map['checklist_types_json'] = Variable<String>(checklistTypesJson.value);
    }
    if (workPermitsJson.present) {
      map['work_permits_json'] = Variable<String>(workPermitsJson.value);
    }
    if (workplace.present) {
      map['workplace'] = Variable<String>(workplace.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (violationsCount.present) {
      map['violations_count'] = Variable<int>(violationsCount.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedInspectionsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('inspectionNo: $inspectionNo, ')
          ..write('enterpriseId: $enterpriseId, ')
          ..write('departmentId: $departmentId, ')
          ..write('contractorOrganizationId: $contractorOrganizationId, ')
          ..write('primaryInspectorId: $primaryInspectorId, ')
          ..write('status: $status, ')
          ..write('checklistTypesJson: $checklistTypesJson, ')
          ..write('workPermitsJson: $workPermitsJson, ')
          ..write('workplace: $workplace, ')
          ..write('source: $source, ')
          ..write('score: $score, ')
          ..write('violationsCount: $violationsCount, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncState: $syncState, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedChecklistsTable extends CachedChecklists
    with TableInfo<$CachedChecklistsTable, CachedChecklist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedChecklistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _inspectionIdMeta = const VerificationMeta(
    'inspectionId',
  );
  @override
  late final GeneratedColumn<String> inspectionId = GeneratedColumn<String>(
    'inspection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checklistTypeCodeMeta = const VerificationMeta(
    'checklistTypeCode',
  );
  @override
  late final GeneratedColumn<String> checklistTypeCode =
      GeneratedColumn<String>(
        'checklist_type_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _checklistNameMeta = const VerificationMeta(
    'checklistName',
  );
  @override
  late final GeneratedColumn<String> checklistName = GeneratedColumn<String>(
    'checklist_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    inspectionId,
    templateId,
    checklistTypeCode,
    checklistName,
    status,
    serverUpdatedAt,
    isDeleted,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_checklists';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedChecklist> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('inspection_id')) {
      context.handle(
        _inspectionIdMeta,
        inspectionId.isAcceptableOrUnknown(
          data['inspection_id']!,
          _inspectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inspectionIdMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('checklist_type_code')) {
      context.handle(
        _checklistTypeCodeMeta,
        checklistTypeCode.isAcceptableOrUnknown(
          data['checklist_type_code']!,
          _checklistTypeCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checklistTypeCodeMeta);
    }
    if (data.containsKey('checklist_name')) {
      context.handle(
        _checklistNameMeta,
        checklistName.isAcceptableOrUnknown(
          data['checklist_name']!,
          _checklistNameMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedChecklist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedChecklist(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      inspectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inspection_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      checklistTypeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checklist_type_code'],
      )!,
      checklistName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checklist_name'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedChecklistsTable createAlias(String alias) {
    return $CachedChecklistsTable(attachedDatabase, alias);
  }
}

class CachedChecklist extends DataClass implements Insertable<CachedChecklist> {
  final String id;
  final String userId;
  final String inspectionId;
  final String? templateId;
  final String checklistTypeCode;
  final String? checklistName;
  final String? status;
  final DateTime? serverUpdatedAt;
  final bool isDeleted;
  final DateTime updatedAt;
  const CachedChecklist({
    required this.id,
    required this.userId,
    required this.inspectionId,
    this.templateId,
    required this.checklistTypeCode,
    this.checklistName,
    this.status,
    this.serverUpdatedAt,
    required this.isDeleted,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['inspection_id'] = Variable<String>(inspectionId);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    map['checklist_type_code'] = Variable<String>(checklistTypeCode);
    if (!nullToAbsent || checklistName != null) {
      map['checklist_name'] = Variable<String>(checklistName);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedChecklistsCompanion toCompanion(bool nullToAbsent) {
    return CachedChecklistsCompanion(
      id: Value(id),
      userId: Value(userId),
      inspectionId: Value(inspectionId),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      checklistTypeCode: Value(checklistTypeCode),
      checklistName: checklistName == null && nullToAbsent
          ? const Value.absent()
          : Value(checklistName),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedChecklist.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedChecklist(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      inspectionId: serializer.fromJson<String>(json['inspectionId']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      checklistTypeCode: serializer.fromJson<String>(json['checklistTypeCode']),
      checklistName: serializer.fromJson<String?>(json['checklistName']),
      status: serializer.fromJson<String?>(json['status']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'inspectionId': serializer.toJson<String>(inspectionId),
      'templateId': serializer.toJson<String?>(templateId),
      'checklistTypeCode': serializer.toJson<String>(checklistTypeCode),
      'checklistName': serializer.toJson<String?>(checklistName),
      'status': serializer.toJson<String?>(status),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedChecklist copyWith({
    String? id,
    String? userId,
    String? inspectionId,
    Value<String?> templateId = const Value.absent(),
    String? checklistTypeCode,
    Value<String?> checklistName = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    bool? isDeleted,
    DateTime? updatedAt,
  }) => CachedChecklist(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    inspectionId: inspectionId ?? this.inspectionId,
    templateId: templateId.present ? templateId.value : this.templateId,
    checklistTypeCode: checklistTypeCode ?? this.checklistTypeCode,
    checklistName: checklistName.present
        ? checklistName.value
        : this.checklistName,
    status: status.present ? status.value : this.status,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    isDeleted: isDeleted ?? this.isDeleted,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedChecklist copyWithCompanion(CachedChecklistsCompanion data) {
    return CachedChecklist(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      inspectionId: data.inspectionId.present
          ? data.inspectionId.value
          : this.inspectionId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      checklistTypeCode: data.checklistTypeCode.present
          ? data.checklistTypeCode.value
          : this.checklistTypeCode,
      checklistName: data.checklistName.present
          ? data.checklistName.value
          : this.checklistName,
      status: data.status.present ? data.status.value : this.status,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedChecklist(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('inspectionId: $inspectionId, ')
          ..write('templateId: $templateId, ')
          ..write('checklistTypeCode: $checklistTypeCode, ')
          ..write('checklistName: $checklistName, ')
          ..write('status: $status, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    inspectionId,
    templateId,
    checklistTypeCode,
    checklistName,
    status,
    serverUpdatedAt,
    isDeleted,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedChecklist &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.inspectionId == this.inspectionId &&
          other.templateId == this.templateId &&
          other.checklistTypeCode == this.checklistTypeCode &&
          other.checklistName == this.checklistName &&
          other.status == this.status &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt);
}

class CachedChecklistsCompanion extends UpdateCompanion<CachedChecklist> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> inspectionId;
  final Value<String?> templateId;
  final Value<String> checklistTypeCode;
  final Value<String?> checklistName;
  final Value<String?> status;
  final Value<DateTime?> serverUpdatedAt;
  final Value<bool> isDeleted;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedChecklistsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.inspectionId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.checklistTypeCode = const Value.absent(),
    this.checklistName = const Value.absent(),
    this.status = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedChecklistsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String inspectionId,
    this.templateId = const Value.absent(),
    required String checklistTypeCode,
    this.checklistName = const Value.absent(),
    this.status = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       inspectionId = Value(inspectionId),
       checklistTypeCode = Value(checklistTypeCode),
       updatedAt = Value(updatedAt);
  static Insertable<CachedChecklist> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? inspectionId,
    Expression<String>? templateId,
    Expression<String>? checklistTypeCode,
    Expression<String>? checklistName,
    Expression<String>? status,
    Expression<DateTime>? serverUpdatedAt,
    Expression<bool>? isDeleted,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (inspectionId != null) 'inspection_id': inspectionId,
      if (templateId != null) 'template_id': templateId,
      if (checklistTypeCode != null) 'checklist_type_code': checklistTypeCode,
      if (checklistName != null) 'checklist_name': checklistName,
      if (status != null) 'status': status,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedChecklistsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? inspectionId,
    Value<String?>? templateId,
    Value<String>? checklistTypeCode,
    Value<String?>? checklistName,
    Value<String?>? status,
    Value<DateTime?>? serverUpdatedAt,
    Value<bool>? isDeleted,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedChecklistsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      inspectionId: inspectionId ?? this.inspectionId,
      templateId: templateId ?? this.templateId,
      checklistTypeCode: checklistTypeCode ?? this.checklistTypeCode,
      checklistName: checklistName ?? this.checklistName,
      status: status ?? this.status,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (inspectionId.present) {
      map['inspection_id'] = Variable<String>(inspectionId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (checklistTypeCode.present) {
      map['checklist_type_code'] = Variable<String>(checklistTypeCode.value);
    }
    if (checklistName.present) {
      map['checklist_name'] = Variable<String>(checklistName.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedChecklistsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('inspectionId: $inspectionId, ')
          ..write('templateId: $templateId, ')
          ..write('checklistTypeCode: $checklistTypeCode, ')
          ..write('checklistName: $checklistName, ')
          ..write('status: $status, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedQuestionsTable extends CachedQuestions
    with TableInfo<$CachedQuestionsTable, CachedQuestion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedQuestionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _checklistIdMeta = const VerificationMeta(
    'checklistId',
  );
  @override
  late final GeneratedColumn<String> checklistId = GeneratedColumn<String>(
    'checklist_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    checklistId,
    userId,
    payloadJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_questions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedQuestion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('checklist_id')) {
      context.handle(
        _checklistIdMeta,
        checklistId.isAcceptableOrUnknown(
          data['checklist_id']!,
          _checklistIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checklistIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {checklistId};
  @override
  CachedQuestion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedQuestion(
      checklistId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checklist_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedQuestionsTable createAlias(String alias) {
    return $CachedQuestionsTable(attachedDatabase, alias);
  }
}

class CachedQuestion extends DataClass implements Insertable<CachedQuestion> {
  final String checklistId;
  final String userId;
  final String payloadJson;
  final DateTime updatedAt;
  const CachedQuestion({
    required this.checklistId,
    required this.userId,
    required this.payloadJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['checklist_id'] = Variable<String>(checklistId);
    map['user_id'] = Variable<String>(userId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedQuestionsCompanion toCompanion(bool nullToAbsent) {
    return CachedQuestionsCompanion(
      checklistId: Value(checklistId),
      userId: Value(userId),
      payloadJson: Value(payloadJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedQuestion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedQuestion(
      checklistId: serializer.fromJson<String>(json['checklistId']),
      userId: serializer.fromJson<String>(json['userId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'checklistId': serializer.toJson<String>(checklistId),
      'userId': serializer.toJson<String>(userId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedQuestion copyWith({
    String? checklistId,
    String? userId,
    String? payloadJson,
    DateTime? updatedAt,
  }) => CachedQuestion(
    checklistId: checklistId ?? this.checklistId,
    userId: userId ?? this.userId,
    payloadJson: payloadJson ?? this.payloadJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedQuestion copyWithCompanion(CachedQuestionsCompanion data) {
    return CachedQuestion(
      checklistId: data.checklistId.present
          ? data.checklistId.value
          : this.checklistId,
      userId: data.userId.present ? data.userId.value : this.userId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedQuestion(')
          ..write('checklistId: $checklistId, ')
          ..write('userId: $userId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(checklistId, userId, payloadJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedQuestion &&
          other.checklistId == this.checklistId &&
          other.userId == this.userId &&
          other.payloadJson == this.payloadJson &&
          other.updatedAt == this.updatedAt);
}

class CachedQuestionsCompanion extends UpdateCompanion<CachedQuestion> {
  final Value<String> checklistId;
  final Value<String> userId;
  final Value<String> payloadJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedQuestionsCompanion({
    this.checklistId = const Value.absent(),
    this.userId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedQuestionsCompanion.insert({
    required String checklistId,
    this.userId = const Value.absent(),
    required String payloadJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : checklistId = Value(checklistId),
       payloadJson = Value(payloadJson),
       updatedAt = Value(updatedAt);
  static Insertable<CachedQuestion> custom({
    Expression<String>? checklistId,
    Expression<String>? userId,
    Expression<String>? payloadJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (checklistId != null) 'checklist_id': checklistId,
      if (userId != null) 'user_id': userId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedQuestionsCompanion copyWith({
    Value<String>? checklistId,
    Value<String>? userId,
    Value<String>? payloadJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedQuestionsCompanion(
      checklistId: checklistId ?? this.checklistId,
      userId: userId ?? this.userId,
      payloadJson: payloadJson ?? this.payloadJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (checklistId.present) {
      map['checklist_id'] = Variable<String>(checklistId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedQuestionsCompanion(')
          ..write('checklistId: $checklistId, ')
          ..write('userId: $userId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAnswersTable extends LocalAnswers
    with TableInfo<$LocalAnswersTable, LocalAnswer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAnswersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _inspectionChecklistIdMeta =
      const VerificationMeta('inspectionChecklistId');
  @override
  late final GeneratedColumn<String> inspectionChecklistId =
      GeneratedColumn<String>(
        'inspection_checklist_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _checklistItemIdMeta = const VerificationMeta(
    'checklistItemId',
  );
  @override
  late final GeneratedColumn<String> checklistItemId = GeneratedColumn<String>(
    'checklist_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _naSubtypeMeta = const VerificationMeta(
    'naSubtype',
  );
  @override
  late final GeneratedColumn<String> naSubtype = GeneratedColumn<String>(
    'na_subtype',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta(
    'answeredAt',
  );
  @override
  late final GeneratedColumn<DateTime> answeredAt = GeneratedColumn<DateTime>(
    'answered_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverAnswerIdMeta = const VerificationMeta(
    'serverAnswerId',
  );
  @override
  late final GeneratedColumn<String> serverAnswerId = GeneratedColumn<String>(
    'server_answer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isOfflineMeta = const VerificationMeta(
    'isOffline',
  );
  @override
  late final GeneratedColumn<bool> isOffline = GeneratedColumn<bool>(
    'is_offline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_offline" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isAutoMeta = const VerificationMeta('isAuto');
  @override
  late final GeneratedColumn<bool> isAuto = GeneratedColumn<bool>(
    'is_auto',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_auto" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    userId,
    inspectionChecklistId,
    checklistItemId,
    status,
    naSubtype,
    comment,
    answeredAt,
    serverAnswerId,
    isOffline,
    syncedAt,
    dirty,
    isAuto,
    updatedAt,
    serverUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_answers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAnswer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('inspection_checklist_id')) {
      context.handle(
        _inspectionChecklistIdMeta,
        inspectionChecklistId.isAcceptableOrUnknown(
          data['inspection_checklist_id']!,
          _inspectionChecklistIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inspectionChecklistIdMeta);
    }
    if (data.containsKey('checklist_item_id')) {
      context.handle(
        _checklistItemIdMeta,
        checklistItemId.isAcceptableOrUnknown(
          data['checklist_item_id']!,
          _checklistItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checklistItemIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('na_subtype')) {
      context.handle(
        _naSubtypeMeta,
        naSubtype.isAcceptableOrUnknown(data['na_subtype']!, _naSubtypeMeta),
      );
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('answered_at')) {
      context.handle(
        _answeredAtMeta,
        answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta),
      );
    }
    if (data.containsKey('server_answer_id')) {
      context.handle(
        _serverAnswerIdMeta,
        serverAnswerId.isAcceptableOrUnknown(
          data['server_answer_id']!,
          _serverAnswerIdMeta,
        ),
      );
    }
    if (data.containsKey('is_offline')) {
      context.handle(
        _isOfflineMeta,
        isOffline.isAcceptableOrUnknown(data['is_offline']!, _isOfflineMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    }
    if (data.containsKey('is_auto')) {
      context.handle(
        _isAutoMeta,
        isAuto.isAcceptableOrUnknown(data['is_auto']!, _isAutoMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  LocalAnswer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAnswer(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      inspectionChecklistId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inspection_checklist_id'],
      )!,
      checklistItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checklist_item_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      naSubtype: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}na_subtype'],
      ),
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      answeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}answered_at'],
      ),
      serverAnswerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_answer_id'],
      ),
      isOffline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_offline'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
      isAuto: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_auto'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
    );
  }

  @override
  $LocalAnswersTable createAlias(String alias) {
    return $LocalAnswersTable(attachedDatabase, alias);
  }
}

class LocalAnswer extends DataClass implements Insertable<LocalAnswer> {
  /// Локальный идентификатор (uuid). Он же `client_answer_id` для сервера.
  final String localId;
  final String userId;
  final String inspectionChecklistId;
  final String checklistItemId;
  final String status;
  final String? naSubtype;
  final String? comment;
  final DateTime? answeredAt;

  /// ID ответа на сервере (после синхронизации).
  final String? serverAnswerId;
  final bool isOffline;
  final DateTime? syncedAt;

  /// `true` — есть несинхронизированные изменения.
  final bool dirty;

  /// `true` — ответ установлен автоматически по зависимости пунктов.
  final bool isAuto;

  /// Время последней правки ответа на устройстве (UTC) — уходит на сервер
  /// как `client_updated_at`.
  final DateTime updatedAt;

  /// Известная версия серверного ответа (`updated_at`) — база для
  /// оптимистической блокировки при синхронизации.
  final DateTime? serverUpdatedAt;
  const LocalAnswer({
    required this.localId,
    required this.userId,
    required this.inspectionChecklistId,
    required this.checklistItemId,
    required this.status,
    this.naSubtype,
    this.comment,
    this.answeredAt,
    this.serverAnswerId,
    required this.isOffline,
    this.syncedAt,
    required this.dirty,
    required this.isAuto,
    required this.updatedAt,
    this.serverUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    map['user_id'] = Variable<String>(userId);
    map['inspection_checklist_id'] = Variable<String>(inspectionChecklistId);
    map['checklist_item_id'] = Variable<String>(checklistItemId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || naSubtype != null) {
      map['na_subtype'] = Variable<String>(naSubtype);
    }
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || answeredAt != null) {
      map['answered_at'] = Variable<DateTime>(answeredAt);
    }
    if (!nullToAbsent || serverAnswerId != null) {
      map['server_answer_id'] = Variable<String>(serverAnswerId);
    }
    map['is_offline'] = Variable<bool>(isOffline);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    map['dirty'] = Variable<bool>(dirty);
    map['is_auto'] = Variable<bool>(isAuto);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    return map;
  }

  LocalAnswersCompanion toCompanion(bool nullToAbsent) {
    return LocalAnswersCompanion(
      localId: Value(localId),
      userId: Value(userId),
      inspectionChecklistId: Value(inspectionChecklistId),
      checklistItemId: Value(checklistItemId),
      status: Value(status),
      naSubtype: naSubtype == null && nullToAbsent
          ? const Value.absent()
          : Value(naSubtype),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      answeredAt: answeredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(answeredAt),
      serverAnswerId: serverAnswerId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverAnswerId),
      isOffline: Value(isOffline),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      dirty: Value(dirty),
      isAuto: Value(isAuto),
      updatedAt: Value(updatedAt),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
    );
  }

  factory LocalAnswer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAnswer(
      localId: serializer.fromJson<String>(json['localId']),
      userId: serializer.fromJson<String>(json['userId']),
      inspectionChecklistId: serializer.fromJson<String>(
        json['inspectionChecklistId'],
      ),
      checklistItemId: serializer.fromJson<String>(json['checklistItemId']),
      status: serializer.fromJson<String>(json['status']),
      naSubtype: serializer.fromJson<String?>(json['naSubtype']),
      comment: serializer.fromJson<String?>(json['comment']),
      answeredAt: serializer.fromJson<DateTime?>(json['answeredAt']),
      serverAnswerId: serializer.fromJson<String?>(json['serverAnswerId']),
      isOffline: serializer.fromJson<bool>(json['isOffline']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      isAuto: serializer.fromJson<bool>(json['isAuto']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'userId': serializer.toJson<String>(userId),
      'inspectionChecklistId': serializer.toJson<String>(inspectionChecklistId),
      'checklistItemId': serializer.toJson<String>(checklistItemId),
      'status': serializer.toJson<String>(status),
      'naSubtype': serializer.toJson<String?>(naSubtype),
      'comment': serializer.toJson<String?>(comment),
      'answeredAt': serializer.toJson<DateTime?>(answeredAt),
      'serverAnswerId': serializer.toJson<String?>(serverAnswerId),
      'isOffline': serializer.toJson<bool>(isOffline),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'dirty': serializer.toJson<bool>(dirty),
      'isAuto': serializer.toJson<bool>(isAuto),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
    };
  }

  LocalAnswer copyWith({
    String? localId,
    String? userId,
    String? inspectionChecklistId,
    String? checklistItemId,
    String? status,
    Value<String?> naSubtype = const Value.absent(),
    Value<String?> comment = const Value.absent(),
    Value<DateTime?> answeredAt = const Value.absent(),
    Value<String?> serverAnswerId = const Value.absent(),
    bool? isOffline,
    Value<DateTime?> syncedAt = const Value.absent(),
    bool? dirty,
    bool? isAuto,
    DateTime? updatedAt,
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
  }) => LocalAnswer(
    localId: localId ?? this.localId,
    userId: userId ?? this.userId,
    inspectionChecklistId: inspectionChecklistId ?? this.inspectionChecklistId,
    checklistItemId: checklistItemId ?? this.checklistItemId,
    status: status ?? this.status,
    naSubtype: naSubtype.present ? naSubtype.value : this.naSubtype,
    comment: comment.present ? comment.value : this.comment,
    answeredAt: answeredAt.present ? answeredAt.value : this.answeredAt,
    serverAnswerId: serverAnswerId.present
        ? serverAnswerId.value
        : this.serverAnswerId,
    isOffline: isOffline ?? this.isOffline,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    dirty: dirty ?? this.dirty,
    isAuto: isAuto ?? this.isAuto,
    updatedAt: updatedAt ?? this.updatedAt,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
  );
  LocalAnswer copyWithCompanion(LocalAnswersCompanion data) {
    return LocalAnswer(
      localId: data.localId.present ? data.localId.value : this.localId,
      userId: data.userId.present ? data.userId.value : this.userId,
      inspectionChecklistId: data.inspectionChecklistId.present
          ? data.inspectionChecklistId.value
          : this.inspectionChecklistId,
      checklistItemId: data.checklistItemId.present
          ? data.checklistItemId.value
          : this.checklistItemId,
      status: data.status.present ? data.status.value : this.status,
      naSubtype: data.naSubtype.present ? data.naSubtype.value : this.naSubtype,
      comment: data.comment.present ? data.comment.value : this.comment,
      answeredAt: data.answeredAt.present
          ? data.answeredAt.value
          : this.answeredAt,
      serverAnswerId: data.serverAnswerId.present
          ? data.serverAnswerId.value
          : this.serverAnswerId,
      isOffline: data.isOffline.present ? data.isOffline.value : this.isOffline,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      isAuto: data.isAuto.present ? data.isAuto.value : this.isAuto,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAnswer(')
          ..write('localId: $localId, ')
          ..write('userId: $userId, ')
          ..write('inspectionChecklistId: $inspectionChecklistId, ')
          ..write('checklistItemId: $checklistItemId, ')
          ..write('status: $status, ')
          ..write('naSubtype: $naSubtype, ')
          ..write('comment: $comment, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('serverAnswerId: $serverAnswerId, ')
          ..write('isOffline: $isOffline, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('dirty: $dirty, ')
          ..write('isAuto: $isAuto, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    userId,
    inspectionChecklistId,
    checklistItemId,
    status,
    naSubtype,
    comment,
    answeredAt,
    serverAnswerId,
    isOffline,
    syncedAt,
    dirty,
    isAuto,
    updatedAt,
    serverUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAnswer &&
          other.localId == this.localId &&
          other.userId == this.userId &&
          other.inspectionChecklistId == this.inspectionChecklistId &&
          other.checklistItemId == this.checklistItemId &&
          other.status == this.status &&
          other.naSubtype == this.naSubtype &&
          other.comment == this.comment &&
          other.answeredAt == this.answeredAt &&
          other.serverAnswerId == this.serverAnswerId &&
          other.isOffline == this.isOffline &&
          other.syncedAt == this.syncedAt &&
          other.dirty == this.dirty &&
          other.isAuto == this.isAuto &&
          other.updatedAt == this.updatedAt &&
          other.serverUpdatedAt == this.serverUpdatedAt);
}

class LocalAnswersCompanion extends UpdateCompanion<LocalAnswer> {
  final Value<String> localId;
  final Value<String> userId;
  final Value<String> inspectionChecklistId;
  final Value<String> checklistItemId;
  final Value<String> status;
  final Value<String?> naSubtype;
  final Value<String?> comment;
  final Value<DateTime?> answeredAt;
  final Value<String?> serverAnswerId;
  final Value<bool> isOffline;
  final Value<DateTime?> syncedAt;
  final Value<bool> dirty;
  final Value<bool> isAuto;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> serverUpdatedAt;
  final Value<int> rowid;
  const LocalAnswersCompanion({
    this.localId = const Value.absent(),
    this.userId = const Value.absent(),
    this.inspectionChecklistId = const Value.absent(),
    this.checklistItemId = const Value.absent(),
    this.status = const Value.absent(),
    this.naSubtype = const Value.absent(),
    this.comment = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.serverAnswerId = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.isAuto = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAnswersCompanion.insert({
    required String localId,
    this.userId = const Value.absent(),
    required String inspectionChecklistId,
    required String checklistItemId,
    required String status,
    this.naSubtype = const Value.absent(),
    this.comment = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.serverAnswerId = const Value.absent(),
    this.isOffline = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.dirty = const Value.absent(),
    this.isAuto = const Value.absent(),
    required DateTime updatedAt,
    this.serverUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       inspectionChecklistId = Value(inspectionChecklistId),
       checklistItemId = Value(checklistItemId),
       status = Value(status),
       updatedAt = Value(updatedAt);
  static Insertable<LocalAnswer> custom({
    Expression<String>? localId,
    Expression<String>? userId,
    Expression<String>? inspectionChecklistId,
    Expression<String>? checklistItemId,
    Expression<String>? status,
    Expression<String>? naSubtype,
    Expression<String>? comment,
    Expression<DateTime>? answeredAt,
    Expression<String>? serverAnswerId,
    Expression<bool>? isOffline,
    Expression<DateTime>? syncedAt,
    Expression<bool>? dirty,
    Expression<bool>? isAuto,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? serverUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (userId != null) 'user_id': userId,
      if (inspectionChecklistId != null)
        'inspection_checklist_id': inspectionChecklistId,
      if (checklistItemId != null) 'checklist_item_id': checklistItemId,
      if (status != null) 'status': status,
      if (naSubtype != null) 'na_subtype': naSubtype,
      if (comment != null) 'comment': comment,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (serverAnswerId != null) 'server_answer_id': serverAnswerId,
      if (isOffline != null) 'is_offline': isOffline,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (dirty != null) 'dirty': dirty,
      if (isAuto != null) 'is_auto': isAuto,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAnswersCompanion copyWith({
    Value<String>? localId,
    Value<String>? userId,
    Value<String>? inspectionChecklistId,
    Value<String>? checklistItemId,
    Value<String>? status,
    Value<String?>? naSubtype,
    Value<String?>? comment,
    Value<DateTime?>? answeredAt,
    Value<String?>? serverAnswerId,
    Value<bool>? isOffline,
    Value<DateTime?>? syncedAt,
    Value<bool>? dirty,
    Value<bool>? isAuto,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? serverUpdatedAt,
    Value<int>? rowid,
  }) {
    return LocalAnswersCompanion(
      localId: localId ?? this.localId,
      userId: userId ?? this.userId,
      inspectionChecklistId:
          inspectionChecklistId ?? this.inspectionChecklistId,
      checklistItemId: checklistItemId ?? this.checklistItemId,
      status: status ?? this.status,
      naSubtype: naSubtype ?? this.naSubtype,
      comment: comment ?? this.comment,
      answeredAt: answeredAt ?? this.answeredAt,
      serverAnswerId: serverAnswerId ?? this.serverAnswerId,
      isOffline: isOffline ?? this.isOffline,
      syncedAt: syncedAt ?? this.syncedAt,
      dirty: dirty ?? this.dirty,
      isAuto: isAuto ?? this.isAuto,
      updatedAt: updatedAt ?? this.updatedAt,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (inspectionChecklistId.present) {
      map['inspection_checklist_id'] = Variable<String>(
        inspectionChecklistId.value,
      );
    }
    if (checklistItemId.present) {
      map['checklist_item_id'] = Variable<String>(checklistItemId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (naSubtype.present) {
      map['na_subtype'] = Variable<String>(naSubtype.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<DateTime>(answeredAt.value);
    }
    if (serverAnswerId.present) {
      map['server_answer_id'] = Variable<String>(serverAnswerId.value);
    }
    if (isOffline.present) {
      map['is_offline'] = Variable<bool>(isOffline.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (isAuto.present) {
      map['is_auto'] = Variable<bool>(isAuto.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAnswersCompanion(')
          ..write('localId: $localId, ')
          ..write('userId: $userId, ')
          ..write('inspectionChecklistId: $inspectionChecklistId, ')
          ..write('checklistItemId: $checklistItemId, ')
          ..write('status: $status, ')
          ..write('naSubtype: $naSubtype, ')
          ..write('comment: $comment, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('serverAnswerId: $serverAnswerId, ')
          ..write('isOffline: $isOffline, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('dirty: $dirty, ')
          ..write('isAuto: $isAuto, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPhotosTable extends LocalPhotos
    with TableInfo<$LocalPhotosTable, LocalPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _answerLocalIdMeta = const VerificationMeta(
    'answerLocalId',
  );
  @override
  late final GeneratedColumn<String> answerLocalId = GeneratedColumn<String>(
    'answer_local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta(
    'uploaded',
  );
  @override
  late final GeneratedColumn<bool> uploaded = GeneratedColumn<bool>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("uploaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _serverPhotoIdMeta = const VerificationMeta(
    'serverPhotoId',
  );
  @override
  late final GeneratedColumn<String> serverPhotoId = GeneratedColumn<String>(
    'server_photo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    userId,
    answerLocalId,
    localPath,
    mimeType,
    fileSize,
    latitude,
    longitude,
    uploaded,
    serverPhotoId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('answer_local_id')) {
      context.handle(
        _answerLocalIdMeta,
        answerLocalId.isAcceptableOrUnknown(
          data['answer_local_id']!,
          _answerLocalIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_answerLocalIdMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    if (data.containsKey('server_photo_id')) {
      context.handle(
        _serverPhotoIdMeta,
        serverPhotoId.isAcceptableOrUnknown(
          data['server_photo_id']!,
          _serverPhotoIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  LocalPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPhoto(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      answerLocalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_local_id'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uploaded'],
      )!,
      serverPhotoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_photo_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LocalPhotosTable createAlias(String alias) {
    return $LocalPhotosTable(attachedDatabase, alias);
  }
}

class LocalPhoto extends DataClass implements Insertable<LocalPhoto> {
  final String localId;
  final String userId;

  /// Локальный ID ответа (LocalAnswers.localId).
  final String answerLocalId;
  final String localPath;
  final String? mimeType;
  final int? fileSize;
  final double? latitude;
  final double? longitude;
  final bool uploaded;
  final String? serverPhotoId;
  final DateTime createdAt;
  const LocalPhoto({
    required this.localId,
    required this.userId,
    required this.answerLocalId,
    required this.localPath,
    this.mimeType,
    this.fileSize,
    this.latitude,
    this.longitude,
    required this.uploaded,
    this.serverPhotoId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    map['user_id'] = Variable<String>(userId);
    map['answer_local_id'] = Variable<String>(answerLocalId);
    map['local_path'] = Variable<String>(localPath);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || fileSize != null) {
      map['file_size'] = Variable<int>(fileSize);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    map['uploaded'] = Variable<bool>(uploaded);
    if (!nullToAbsent || serverPhotoId != null) {
      map['server_photo_id'] = Variable<String>(serverPhotoId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalPhotosCompanion toCompanion(bool nullToAbsent) {
    return LocalPhotosCompanion(
      localId: Value(localId),
      userId: Value(userId),
      answerLocalId: Value(answerLocalId),
      localPath: Value(localPath),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      fileSize: fileSize == null && nullToAbsent
          ? const Value.absent()
          : Value(fileSize),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      uploaded: Value(uploaded),
      serverPhotoId: serverPhotoId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverPhotoId),
      createdAt: Value(createdAt),
    );
  }

  factory LocalPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPhoto(
      localId: serializer.fromJson<String>(json['localId']),
      userId: serializer.fromJson<String>(json['userId']),
      answerLocalId: serializer.fromJson<String>(json['answerLocalId']),
      localPath: serializer.fromJson<String>(json['localPath']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      fileSize: serializer.fromJson<int?>(json['fileSize']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      uploaded: serializer.fromJson<bool>(json['uploaded']),
      serverPhotoId: serializer.fromJson<String?>(json['serverPhotoId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'userId': serializer.toJson<String>(userId),
      'answerLocalId': serializer.toJson<String>(answerLocalId),
      'localPath': serializer.toJson<String>(localPath),
      'mimeType': serializer.toJson<String?>(mimeType),
      'fileSize': serializer.toJson<int?>(fileSize),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'uploaded': serializer.toJson<bool>(uploaded),
      'serverPhotoId': serializer.toJson<String?>(serverPhotoId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalPhoto copyWith({
    String? localId,
    String? userId,
    String? answerLocalId,
    String? localPath,
    Value<String?> mimeType = const Value.absent(),
    Value<int?> fileSize = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    bool? uploaded,
    Value<String?> serverPhotoId = const Value.absent(),
    DateTime? createdAt,
  }) => LocalPhoto(
    localId: localId ?? this.localId,
    userId: userId ?? this.userId,
    answerLocalId: answerLocalId ?? this.answerLocalId,
    localPath: localPath ?? this.localPath,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    fileSize: fileSize.present ? fileSize.value : this.fileSize,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    uploaded: uploaded ?? this.uploaded,
    serverPhotoId: serverPhotoId.present
        ? serverPhotoId.value
        : this.serverPhotoId,
    createdAt: createdAt ?? this.createdAt,
  );
  LocalPhoto copyWithCompanion(LocalPhotosCompanion data) {
    return LocalPhoto(
      localId: data.localId.present ? data.localId.value : this.localId,
      userId: data.userId.present ? data.userId.value : this.userId,
      answerLocalId: data.answerLocalId.present
          ? data.answerLocalId.value
          : this.answerLocalId,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
      serverPhotoId: data.serverPhotoId.present
          ? data.serverPhotoId.value
          : this.serverPhotoId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPhoto(')
          ..write('localId: $localId, ')
          ..write('userId: $userId, ')
          ..write('answerLocalId: $answerLocalId, ')
          ..write('localPath: $localPath, ')
          ..write('mimeType: $mimeType, ')
          ..write('fileSize: $fileSize, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('uploaded: $uploaded, ')
          ..write('serverPhotoId: $serverPhotoId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    userId,
    answerLocalId,
    localPath,
    mimeType,
    fileSize,
    latitude,
    longitude,
    uploaded,
    serverPhotoId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPhoto &&
          other.localId == this.localId &&
          other.userId == this.userId &&
          other.answerLocalId == this.answerLocalId &&
          other.localPath == this.localPath &&
          other.mimeType == this.mimeType &&
          other.fileSize == this.fileSize &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.uploaded == this.uploaded &&
          other.serverPhotoId == this.serverPhotoId &&
          other.createdAt == this.createdAt);
}

class LocalPhotosCompanion extends UpdateCompanion<LocalPhoto> {
  final Value<String> localId;
  final Value<String> userId;
  final Value<String> answerLocalId;
  final Value<String> localPath;
  final Value<String?> mimeType;
  final Value<int?> fileSize;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<bool> uploaded;
  final Value<String?> serverPhotoId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalPhotosCompanion({
    this.localId = const Value.absent(),
    this.userId = const Value.absent(),
    this.answerLocalId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.serverPhotoId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPhotosCompanion.insert({
    required String localId,
    this.userId = const Value.absent(),
    required String answerLocalId,
    required String localPath,
    this.mimeType = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.serverPhotoId = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       answerLocalId = Value(answerLocalId),
       localPath = Value(localPath),
       createdAt = Value(createdAt);
  static Insertable<LocalPhoto> custom({
    Expression<String>? localId,
    Expression<String>? userId,
    Expression<String>? answerLocalId,
    Expression<String>? localPath,
    Expression<String>? mimeType,
    Expression<int>? fileSize,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<bool>? uploaded,
    Expression<String>? serverPhotoId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (userId != null) 'user_id': userId,
      if (answerLocalId != null) 'answer_local_id': answerLocalId,
      if (localPath != null) 'local_path': localPath,
      if (mimeType != null) 'mime_type': mimeType,
      if (fileSize != null) 'file_size': fileSize,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (uploaded != null) 'uploaded': uploaded,
      if (serverPhotoId != null) 'server_photo_id': serverPhotoId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPhotosCompanion copyWith({
    Value<String>? localId,
    Value<String>? userId,
    Value<String>? answerLocalId,
    Value<String>? localPath,
    Value<String?>? mimeType,
    Value<int?>? fileSize,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<bool>? uploaded,
    Value<String?>? serverPhotoId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return LocalPhotosCompanion(
      localId: localId ?? this.localId,
      userId: userId ?? this.userId,
      answerLocalId: answerLocalId ?? this.answerLocalId,
      localPath: localPath ?? this.localPath,
      mimeType: mimeType ?? this.mimeType,
      fileSize: fileSize ?? this.fileSize,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      uploaded: uploaded ?? this.uploaded,
      serverPhotoId: serverPhotoId ?? this.serverPhotoId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (answerLocalId.present) {
      map['answer_local_id'] = Variable<String>(answerLocalId.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<bool>(uploaded.value);
    }
    if (serverPhotoId.present) {
      map['server_photo_id'] = Variable<String>(serverPhotoId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPhotosCompanion(')
          ..write('localId: $localId, ')
          ..write('userId: $userId, ')
          ..write('answerLocalId: $answerLocalId, ')
          ..write('localPath: $localPath, ')
          ..write('mimeType: $mimeType, ')
          ..write('fileSize: $fileSize, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('uploaded: $uploaded, ')
          ..write('serverPhotoId: $serverPhotoId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplatesTable extends CachedTemplates
    with TableInfo<$CachedTemplatesTable, CachedTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeCodeMeta = const VerificationMeta(
    'typeCode',
  );
  @override
  late final GeneratedColumn<String> typeCode = GeneratedColumn<String>(
    'type_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _enterpriseIdMeta = const VerificationMeta(
    'enterpriseId',
  );
  @override
  late final GeneratedColumn<String> enterpriseId = GeneratedColumn<String>(
    'enterprise_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    name,
    typeCode,
    version,
    isActive,
    enterpriseId,
    serverUpdatedAt,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type_code')) {
      context.handle(
        _typeCodeMeta,
        typeCode.isAcceptableOrUnknown(data['type_code']!, _typeCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeCodeMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('enterprise_id')) {
      context.handle(
        _enterpriseIdMeta,
        enterpriseId.isAcceptableOrUnknown(
          data['enterprise_id']!,
          _enterpriseIdMeta,
        ),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      typeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type_code'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      enterpriseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enterprise_id'],
      ),
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedTemplatesTable createAlias(String alias) {
    return $CachedTemplatesTable(attachedDatabase, alias);
  }
}

class CachedTemplate extends DataClass implements Insertable<CachedTemplate> {
  final String id;
  final String userId;
  final String name;
  final String typeCode;
  final int version;
  final bool isActive;
  final String? enterpriseId;
  final DateTime? serverUpdatedAt;
  final DateTime cachedAt;
  const CachedTemplate({
    required this.id,
    required this.userId,
    required this.name,
    required this.typeCode,
    required this.version,
    required this.isActive,
    this.enterpriseId,
    this.serverUpdatedAt,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['name'] = Variable<String>(name);
    map['type_code'] = Variable<String>(typeCode);
    map['version'] = Variable<int>(version);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || enterpriseId != null) {
      map['enterprise_id'] = Variable<String>(enterpriseId);
    }
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedTemplatesCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplatesCompanion(
      id: Value(id),
      userId: Value(userId),
      name: Value(name),
      typeCode: Value(typeCode),
      version: Value(version),
      isActive: Value(isActive),
      enterpriseId: enterpriseId == null && nullToAbsent
          ? const Value.absent()
          : Value(enterpriseId),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplate(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      name: serializer.fromJson<String>(json['name']),
      typeCode: serializer.fromJson<String>(json['typeCode']),
      version: serializer.fromJson<int>(json['version']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      enterpriseId: serializer.fromJson<String?>(json['enterpriseId']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'name': serializer.toJson<String>(name),
      'typeCode': serializer.toJson<String>(typeCode),
      'version': serializer.toJson<int>(version),
      'isActive': serializer.toJson<bool>(isActive),
      'enterpriseId': serializer.toJson<String?>(enterpriseId),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedTemplate copyWith({
    String? id,
    String? userId,
    String? name,
    String? typeCode,
    int? version,
    bool? isActive,
    Value<String?> enterpriseId = const Value.absent(),
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    DateTime? cachedAt,
  }) => CachedTemplate(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    name: name ?? this.name,
    typeCode: typeCode ?? this.typeCode,
    version: version ?? this.version,
    isActive: isActive ?? this.isActive,
    enterpriseId: enterpriseId.present ? enterpriseId.value : this.enterpriseId,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedTemplate copyWithCompanion(CachedTemplatesCompanion data) {
    return CachedTemplate(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      name: data.name.present ? data.name.value : this.name,
      typeCode: data.typeCode.present ? data.typeCode.value : this.typeCode,
      version: data.version.present ? data.version.value : this.version,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      enterpriseId: data.enterpriseId.present
          ? data.enterpriseId.value
          : this.enterpriseId,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplate(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('typeCode: $typeCode, ')
          ..write('version: $version, ')
          ..write('isActive: $isActive, ')
          ..write('enterpriseId: $enterpriseId, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    name,
    typeCode,
    version,
    isActive,
    enterpriseId,
    serverUpdatedAt,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplate &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.name == this.name &&
          other.typeCode == this.typeCode &&
          other.version == this.version &&
          other.isActive == this.isActive &&
          other.enterpriseId == this.enterpriseId &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.cachedAt == this.cachedAt);
}

class CachedTemplatesCompanion extends UpdateCompanion<CachedTemplate> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> name;
  final Value<String> typeCode;
  final Value<int> version;
  final Value<bool> isActive;
  final Value<String?> enterpriseId;
  final Value<DateTime?> serverUpdatedAt;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedTemplatesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.name = const Value.absent(),
    this.typeCode = const Value.absent(),
    this.version = const Value.absent(),
    this.isActive = const Value.absent(),
    this.enterpriseId = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplatesCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String name,
    required String typeCode,
    this.version = const Value.absent(),
    this.isActive = const Value.absent(),
    this.enterpriseId = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       typeCode = Value(typeCode),
       cachedAt = Value(cachedAt);
  static Insertable<CachedTemplate> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? name,
    Expression<String>? typeCode,
    Expression<int>? version,
    Expression<bool>? isActive,
    Expression<String>? enterpriseId,
    Expression<DateTime>? serverUpdatedAt,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (name != null) 'name': name,
      if (typeCode != null) 'type_code': typeCode,
      if (version != null) 'version': version,
      if (isActive != null) 'is_active': isActive,
      if (enterpriseId != null) 'enterprise_id': enterpriseId,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? name,
    Value<String>? typeCode,
    Value<int>? version,
    Value<bool>? isActive,
    Value<String?>? enterpriseId,
    Value<DateTime?>? serverUpdatedAt,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedTemplatesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      typeCode: typeCode ?? this.typeCode,
      version: version ?? this.version,
      isActive: isActive ?? this.isActive,
      enterpriseId: enterpriseId ?? this.enterpriseId,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (typeCode.present) {
      map['type_code'] = Variable<String>(typeCode.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (enterpriseId.present) {
      map['enterprise_id'] = Variable<String>(enterpriseId.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('typeCode: $typeCode, ')
          ..write('version: $version, ')
          ..write('isActive: $isActive, ')
          ..write('enterpriseId: $enterpriseId, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplateSectionsTable extends CachedTemplateSections
    with TableInfo<$CachedTemplateSectionsTable, CachedTemplateSection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplateSectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIndexMeta = const VerificationMeta(
    'orderIndex',
  );
  @override
  late final GeneratedColumn<int> orderIndex = GeneratedColumn<int>(
    'order_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    templateId,
    name,
    orderIndex,
    description,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_template_sections';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplateSection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('order_index')) {
      context.handle(
        _orderIndexMeta,
        orderIndex.isAcceptableOrUnknown(data['order_index']!, _orderIndexMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedTemplateSection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplateSection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      orderIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_index'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
    );
  }

  @override
  $CachedTemplateSectionsTable createAlias(String alias) {
    return $CachedTemplateSectionsTable(attachedDatabase, alias);
  }
}

class CachedTemplateSection extends DataClass
    implements Insertable<CachedTemplateSection> {
  final String id;
  final String userId;
  final String templateId;
  final String name;
  final int orderIndex;
  final String? description;
  const CachedTemplateSection({
    required this.id,
    required this.userId,
    required this.templateId,
    required this.name,
    required this.orderIndex,
    this.description,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['template_id'] = Variable<String>(templateId);
    map['name'] = Variable<String>(name);
    map['order_index'] = Variable<int>(orderIndex);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    return map;
  }

  CachedTemplateSectionsCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplateSectionsCompanion(
      id: Value(id),
      userId: Value(userId),
      templateId: Value(templateId),
      name: Value(name),
      orderIndex: Value(orderIndex),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
    );
  }

  factory CachedTemplateSection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplateSection(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      templateId: serializer.fromJson<String>(json['templateId']),
      name: serializer.fromJson<String>(json['name']),
      orderIndex: serializer.fromJson<int>(json['orderIndex']),
      description: serializer.fromJson<String?>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'templateId': serializer.toJson<String>(templateId),
      'name': serializer.toJson<String>(name),
      'orderIndex': serializer.toJson<int>(orderIndex),
      'description': serializer.toJson<String?>(description),
    };
  }

  CachedTemplateSection copyWith({
    String? id,
    String? userId,
    String? templateId,
    String? name,
    int? orderIndex,
    Value<String?> description = const Value.absent(),
  }) => CachedTemplateSection(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    templateId: templateId ?? this.templateId,
    name: name ?? this.name,
    orderIndex: orderIndex ?? this.orderIndex,
    description: description.present ? description.value : this.description,
  );
  CachedTemplateSection copyWithCompanion(
    CachedTemplateSectionsCompanion data,
  ) {
    return CachedTemplateSection(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      name: data.name.present ? data.name.value : this.name,
      orderIndex: data.orderIndex.present
          ? data.orderIndex.value
          : this.orderIndex,
      description: data.description.present
          ? data.description.value
          : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateSection(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, templateId, name, orderIndex, description);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplateSection &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.templateId == this.templateId &&
          other.name == this.name &&
          other.orderIndex == this.orderIndex &&
          other.description == this.description);
}

class CachedTemplateSectionsCompanion
    extends UpdateCompanion<CachedTemplateSection> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> templateId;
  final Value<String> name;
  final Value<int> orderIndex;
  final Value<String?> description;
  final Value<int> rowid;
  const CachedTemplateSectionsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.name = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplateSectionsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String templateId,
    required String name,
    this.orderIndex = const Value.absent(),
    this.description = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       templateId = Value(templateId),
       name = Value(name);
  static Insertable<CachedTemplateSection> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? templateId,
    Expression<String>? name,
    Expression<int>? orderIndex,
    Expression<String>? description,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (templateId != null) 'template_id': templateId,
      if (name != null) 'name': name,
      if (orderIndex != null) 'order_index': orderIndex,
      if (description != null) 'description': description,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplateSectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? templateId,
    Value<String>? name,
    Value<int>? orderIndex,
    Value<String?>? description,
    Value<int>? rowid,
  }) {
    return CachedTemplateSectionsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      orderIndex: orderIndex ?? this.orderIndex,
      description: description ?? this.description,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (orderIndex.present) {
      map['order_index'] = Variable<int>(orderIndex.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateSectionsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('description: $description, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplateItemsTable extends CachedTemplateItems
    with TableInfo<$CachedTemplateItemsTable, CachedTemplateItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplateItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  @override
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
    'section_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIndexMeta = const VerificationMeta(
    'orderIndex',
  );
  @override
  late final GeneratedColumn<int> orderIndex = GeneratedColumn<int>(
    'order_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    templateId,
    sectionId,
    question,
    orderIndex,
    category,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_template_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplateItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionIdMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('order_index')) {
      context.handle(
        _orderIndexMeta,
        orderIndex.isAcceptableOrUnknown(data['order_index']!, _orderIndexMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedTemplateItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplateItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_id'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      orderIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_index'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
    );
  }

  @override
  $CachedTemplateItemsTable createAlias(String alias) {
    return $CachedTemplateItemsTable(attachedDatabase, alias);
  }
}

class CachedTemplateItem extends DataClass
    implements Insertable<CachedTemplateItem> {
  final String id;
  final String userId;
  final String templateId;
  final String sectionId;
  final String question;
  final int orderIndex;
  final String? category;
  const CachedTemplateItem({
    required this.id,
    required this.userId,
    required this.templateId,
    required this.sectionId,
    required this.question,
    required this.orderIndex,
    this.category,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['template_id'] = Variable<String>(templateId);
    map['section_id'] = Variable<String>(sectionId);
    map['question'] = Variable<String>(question);
    map['order_index'] = Variable<int>(orderIndex);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    return map;
  }

  CachedTemplateItemsCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplateItemsCompanion(
      id: Value(id),
      userId: Value(userId),
      templateId: Value(templateId),
      sectionId: Value(sectionId),
      question: Value(question),
      orderIndex: Value(orderIndex),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
    );
  }

  factory CachedTemplateItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplateItem(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      templateId: serializer.fromJson<String>(json['templateId']),
      sectionId: serializer.fromJson<String>(json['sectionId']),
      question: serializer.fromJson<String>(json['question']),
      orderIndex: serializer.fromJson<int>(json['orderIndex']),
      category: serializer.fromJson<String?>(json['category']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'templateId': serializer.toJson<String>(templateId),
      'sectionId': serializer.toJson<String>(sectionId),
      'question': serializer.toJson<String>(question),
      'orderIndex': serializer.toJson<int>(orderIndex),
      'category': serializer.toJson<String?>(category),
    };
  }

  CachedTemplateItem copyWith({
    String? id,
    String? userId,
    String? templateId,
    String? sectionId,
    String? question,
    int? orderIndex,
    Value<String?> category = const Value.absent(),
  }) => CachedTemplateItem(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    templateId: templateId ?? this.templateId,
    sectionId: sectionId ?? this.sectionId,
    question: question ?? this.question,
    orderIndex: orderIndex ?? this.orderIndex,
    category: category.present ? category.value : this.category,
  );
  CachedTemplateItem copyWithCompanion(CachedTemplateItemsCompanion data) {
    return CachedTemplateItem(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      question: data.question.present ? data.question.value : this.question,
      orderIndex: data.orderIndex.present
          ? data.orderIndex.value
          : this.orderIndex,
      category: data.category.present ? data.category.value : this.category,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItem(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('templateId: $templateId, ')
          ..write('sectionId: $sectionId, ')
          ..write('question: $question, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('category: $category')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    templateId,
    sectionId,
    question,
    orderIndex,
    category,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplateItem &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.templateId == this.templateId &&
          other.sectionId == this.sectionId &&
          other.question == this.question &&
          other.orderIndex == this.orderIndex &&
          other.category == this.category);
}

class CachedTemplateItemsCompanion extends UpdateCompanion<CachedTemplateItem> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> templateId;
  final Value<String> sectionId;
  final Value<String> question;
  final Value<int> orderIndex;
  final Value<String?> category;
  final Value<int> rowid;
  const CachedTemplateItemsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.question = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.category = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplateItemsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String templateId,
    required String sectionId,
    required String question,
    this.orderIndex = const Value.absent(),
    this.category = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       templateId = Value(templateId),
       sectionId = Value(sectionId),
       question = Value(question);
  static Insertable<CachedTemplateItem> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? templateId,
    Expression<String>? sectionId,
    Expression<String>? question,
    Expression<int>? orderIndex,
    Expression<String>? category,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (templateId != null) 'template_id': templateId,
      if (sectionId != null) 'section_id': sectionId,
      if (question != null) 'question': question,
      if (orderIndex != null) 'order_index': orderIndex,
      if (category != null) 'category': category,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplateItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? templateId,
    Value<String>? sectionId,
    Value<String>? question,
    Value<int>? orderIndex,
    Value<String?>? category,
    Value<int>? rowid,
  }) {
    return CachedTemplateItemsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      templateId: templateId ?? this.templateId,
      sectionId: sectionId ?? this.sectionId,
      question: question ?? this.question,
      orderIndex: orderIndex ?? this.orderIndex,
      category: category ?? this.category,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (orderIndex.present) {
      map['order_index'] = Variable<int>(orderIndex.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('templateId: $templateId, ')
          ..write('sectionId: $sectionId, ')
          ..write('question: $question, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('category: $category, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplateItemFlagsTable extends CachedTemplateItemFlags
    with TableInfo<$CachedTemplateItemFlagsTable, CachedTemplateItemFlag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplateItemFlagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _stopWorkMeta = const VerificationMeta(
    'stopWork',
  );
  @override
  late final GeneratedColumn<bool> stopWork = GeneratedColumn<bool>(
    'stop_work',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("stop_work" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _grossViolationMeta = const VerificationMeta(
    'grossViolation',
  );
  @override
  late final GeneratedColumn<bool> grossViolation = GeneratedColumn<bool>(
    'gross_violation',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("gross_violation" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _safetyRuleIdMeta = const VerificationMeta(
    'safetyRuleId',
  );
  @override
  late final GeneratedColumn<String> safetyRuleId = GeneratedColumn<String>(
    'safety_rule_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoRequiredYesMeta = const VerificationMeta(
    'photoRequiredYes',
  );
  @override
  late final GeneratedColumn<bool> photoRequiredYes = GeneratedColumn<bool>(
    'photo_required_yes',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("photo_required_yes" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _photoRequiredNoMeta = const VerificationMeta(
    'photoRequiredNo',
  );
  @override
  late final GeneratedColumn<bool> photoRequiredNo = GeneratedColumn<bool>(
    'photo_required_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("photo_required_no" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _allowNaMeta = const VerificationMeta(
    'allowNa',
  );
  @override
  late final GeneratedColumn<bool> allowNa = GeneratedColumn<bool>(
    'allow_na',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_na" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    userId,
    stopWork,
    grossViolation,
    safetyRuleId,
    photoRequiredYes,
    photoRequiredNo,
    allowNa,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_template_item_flags';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplateItemFlag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('stop_work')) {
      context.handle(
        _stopWorkMeta,
        stopWork.isAcceptableOrUnknown(data['stop_work']!, _stopWorkMeta),
      );
    }
    if (data.containsKey('gross_violation')) {
      context.handle(
        _grossViolationMeta,
        grossViolation.isAcceptableOrUnknown(
          data['gross_violation']!,
          _grossViolationMeta,
        ),
      );
    }
    if (data.containsKey('safety_rule_id')) {
      context.handle(
        _safetyRuleIdMeta,
        safetyRuleId.isAcceptableOrUnknown(
          data['safety_rule_id']!,
          _safetyRuleIdMeta,
        ),
      );
    }
    if (data.containsKey('photo_required_yes')) {
      context.handle(
        _photoRequiredYesMeta,
        photoRequiredYes.isAcceptableOrUnknown(
          data['photo_required_yes']!,
          _photoRequiredYesMeta,
        ),
      );
    }
    if (data.containsKey('photo_required_no')) {
      context.handle(
        _photoRequiredNoMeta,
        photoRequiredNo.isAcceptableOrUnknown(
          data['photo_required_no']!,
          _photoRequiredNoMeta,
        ),
      );
    }
    if (data.containsKey('allow_na')) {
      context.handle(
        _allowNaMeta,
        allowNa.isAcceptableOrUnknown(data['allow_na']!, _allowNaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  CachedTemplateItemFlag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplateItemFlag(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      stopWork: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}stop_work'],
      )!,
      grossViolation: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}gross_violation'],
      )!,
      safetyRuleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}safety_rule_id'],
      ),
      photoRequiredYes: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}photo_required_yes'],
      )!,
      photoRequiredNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}photo_required_no'],
      )!,
      allowNa: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_na'],
      )!,
    );
  }

  @override
  $CachedTemplateItemFlagsTable createAlias(String alias) {
    return $CachedTemplateItemFlagsTable(attachedDatabase, alias);
  }
}

class CachedTemplateItemFlag extends DataClass
    implements Insertable<CachedTemplateItemFlag> {
  final String itemId;
  final String userId;
  final bool stopWork;
  final bool grossViolation;
  final String? safetyRuleId;
  final bool photoRequiredYes;
  final bool photoRequiredNo;
  final bool allowNa;
  const CachedTemplateItemFlag({
    required this.itemId,
    required this.userId,
    required this.stopWork,
    required this.grossViolation,
    this.safetyRuleId,
    required this.photoRequiredYes,
    required this.photoRequiredNo,
    required this.allowNa,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['user_id'] = Variable<String>(userId);
    map['stop_work'] = Variable<bool>(stopWork);
    map['gross_violation'] = Variable<bool>(grossViolation);
    if (!nullToAbsent || safetyRuleId != null) {
      map['safety_rule_id'] = Variable<String>(safetyRuleId);
    }
    map['photo_required_yes'] = Variable<bool>(photoRequiredYes);
    map['photo_required_no'] = Variable<bool>(photoRequiredNo);
    map['allow_na'] = Variable<bool>(allowNa);
    return map;
  }

  CachedTemplateItemFlagsCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplateItemFlagsCompanion(
      itemId: Value(itemId),
      userId: Value(userId),
      stopWork: Value(stopWork),
      grossViolation: Value(grossViolation),
      safetyRuleId: safetyRuleId == null && nullToAbsent
          ? const Value.absent()
          : Value(safetyRuleId),
      photoRequiredYes: Value(photoRequiredYes),
      photoRequiredNo: Value(photoRequiredNo),
      allowNa: Value(allowNa),
    );
  }

  factory CachedTemplateItemFlag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplateItemFlag(
      itemId: serializer.fromJson<String>(json['itemId']),
      userId: serializer.fromJson<String>(json['userId']),
      stopWork: serializer.fromJson<bool>(json['stopWork']),
      grossViolation: serializer.fromJson<bool>(json['grossViolation']),
      safetyRuleId: serializer.fromJson<String?>(json['safetyRuleId']),
      photoRequiredYes: serializer.fromJson<bool>(json['photoRequiredYes']),
      photoRequiredNo: serializer.fromJson<bool>(json['photoRequiredNo']),
      allowNa: serializer.fromJson<bool>(json['allowNa']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'userId': serializer.toJson<String>(userId),
      'stopWork': serializer.toJson<bool>(stopWork),
      'grossViolation': serializer.toJson<bool>(grossViolation),
      'safetyRuleId': serializer.toJson<String?>(safetyRuleId),
      'photoRequiredYes': serializer.toJson<bool>(photoRequiredYes),
      'photoRequiredNo': serializer.toJson<bool>(photoRequiredNo),
      'allowNa': serializer.toJson<bool>(allowNa),
    };
  }

  CachedTemplateItemFlag copyWith({
    String? itemId,
    String? userId,
    bool? stopWork,
    bool? grossViolation,
    Value<String?> safetyRuleId = const Value.absent(),
    bool? photoRequiredYes,
    bool? photoRequiredNo,
    bool? allowNa,
  }) => CachedTemplateItemFlag(
    itemId: itemId ?? this.itemId,
    userId: userId ?? this.userId,
    stopWork: stopWork ?? this.stopWork,
    grossViolation: grossViolation ?? this.grossViolation,
    safetyRuleId: safetyRuleId.present ? safetyRuleId.value : this.safetyRuleId,
    photoRequiredYes: photoRequiredYes ?? this.photoRequiredYes,
    photoRequiredNo: photoRequiredNo ?? this.photoRequiredNo,
    allowNa: allowNa ?? this.allowNa,
  );
  CachedTemplateItemFlag copyWithCompanion(
    CachedTemplateItemFlagsCompanion data,
  ) {
    return CachedTemplateItemFlag(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      userId: data.userId.present ? data.userId.value : this.userId,
      stopWork: data.stopWork.present ? data.stopWork.value : this.stopWork,
      grossViolation: data.grossViolation.present
          ? data.grossViolation.value
          : this.grossViolation,
      safetyRuleId: data.safetyRuleId.present
          ? data.safetyRuleId.value
          : this.safetyRuleId,
      photoRequiredYes: data.photoRequiredYes.present
          ? data.photoRequiredYes.value
          : this.photoRequiredYes,
      photoRequiredNo: data.photoRequiredNo.present
          ? data.photoRequiredNo.value
          : this.photoRequiredNo,
      allowNa: data.allowNa.present ? data.allowNa.value : this.allowNa,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemFlag(')
          ..write('itemId: $itemId, ')
          ..write('userId: $userId, ')
          ..write('stopWork: $stopWork, ')
          ..write('grossViolation: $grossViolation, ')
          ..write('safetyRuleId: $safetyRuleId, ')
          ..write('photoRequiredYes: $photoRequiredYes, ')
          ..write('photoRequiredNo: $photoRequiredNo, ')
          ..write('allowNa: $allowNa')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemId,
    userId,
    stopWork,
    grossViolation,
    safetyRuleId,
    photoRequiredYes,
    photoRequiredNo,
    allowNa,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplateItemFlag &&
          other.itemId == this.itemId &&
          other.userId == this.userId &&
          other.stopWork == this.stopWork &&
          other.grossViolation == this.grossViolation &&
          other.safetyRuleId == this.safetyRuleId &&
          other.photoRequiredYes == this.photoRequiredYes &&
          other.photoRequiredNo == this.photoRequiredNo &&
          other.allowNa == this.allowNa);
}

class CachedTemplateItemFlagsCompanion
    extends UpdateCompanion<CachedTemplateItemFlag> {
  final Value<String> itemId;
  final Value<String> userId;
  final Value<bool> stopWork;
  final Value<bool> grossViolation;
  final Value<String?> safetyRuleId;
  final Value<bool> photoRequiredYes;
  final Value<bool> photoRequiredNo;
  final Value<bool> allowNa;
  final Value<int> rowid;
  const CachedTemplateItemFlagsCompanion({
    this.itemId = const Value.absent(),
    this.userId = const Value.absent(),
    this.stopWork = const Value.absent(),
    this.grossViolation = const Value.absent(),
    this.safetyRuleId = const Value.absent(),
    this.photoRequiredYes = const Value.absent(),
    this.photoRequiredNo = const Value.absent(),
    this.allowNa = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplateItemFlagsCompanion.insert({
    required String itemId,
    this.userId = const Value.absent(),
    this.stopWork = const Value.absent(),
    this.grossViolation = const Value.absent(),
    this.safetyRuleId = const Value.absent(),
    this.photoRequiredYes = const Value.absent(),
    this.photoRequiredNo = const Value.absent(),
    this.allowNa = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId);
  static Insertable<CachedTemplateItemFlag> custom({
    Expression<String>? itemId,
    Expression<String>? userId,
    Expression<bool>? stopWork,
    Expression<bool>? grossViolation,
    Expression<String>? safetyRuleId,
    Expression<bool>? photoRequiredYes,
    Expression<bool>? photoRequiredNo,
    Expression<bool>? allowNa,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (userId != null) 'user_id': userId,
      if (stopWork != null) 'stop_work': stopWork,
      if (grossViolation != null) 'gross_violation': grossViolation,
      if (safetyRuleId != null) 'safety_rule_id': safetyRuleId,
      if (photoRequiredYes != null) 'photo_required_yes': photoRequiredYes,
      if (photoRequiredNo != null) 'photo_required_no': photoRequiredNo,
      if (allowNa != null) 'allow_na': allowNa,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplateItemFlagsCompanion copyWith({
    Value<String>? itemId,
    Value<String>? userId,
    Value<bool>? stopWork,
    Value<bool>? grossViolation,
    Value<String?>? safetyRuleId,
    Value<bool>? photoRequiredYes,
    Value<bool>? photoRequiredNo,
    Value<bool>? allowNa,
    Value<int>? rowid,
  }) {
    return CachedTemplateItemFlagsCompanion(
      itemId: itemId ?? this.itemId,
      userId: userId ?? this.userId,
      stopWork: stopWork ?? this.stopWork,
      grossViolation: grossViolation ?? this.grossViolation,
      safetyRuleId: safetyRuleId ?? this.safetyRuleId,
      photoRequiredYes: photoRequiredYes ?? this.photoRequiredYes,
      photoRequiredNo: photoRequiredNo ?? this.photoRequiredNo,
      allowNa: allowNa ?? this.allowNa,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (stopWork.present) {
      map['stop_work'] = Variable<bool>(stopWork.value);
    }
    if (grossViolation.present) {
      map['gross_violation'] = Variable<bool>(grossViolation.value);
    }
    if (safetyRuleId.present) {
      map['safety_rule_id'] = Variable<String>(safetyRuleId.value);
    }
    if (photoRequiredYes.present) {
      map['photo_required_yes'] = Variable<bool>(photoRequiredYes.value);
    }
    if (photoRequiredNo.present) {
      map['photo_required_no'] = Variable<bool>(photoRequiredNo.value);
    }
    if (allowNa.present) {
      map['allow_na'] = Variable<bool>(allowNa.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemFlagsCompanion(')
          ..write('itemId: $itemId, ')
          ..write('userId: $userId, ')
          ..write('stopWork: $stopWork, ')
          ..write('grossViolation: $grossViolation, ')
          ..write('safetyRuleId: $safetyRuleId, ')
          ..write('photoRequiredYes: $photoRequiredYes, ')
          ..write('photoRequiredNo: $photoRequiredNo, ')
          ..write('allowNa: $allowNa, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplateItemRefsTable extends CachedTemplateItemRefs
    with TableInfo<$CachedTemplateItemRefsTable, CachedTemplateItemRef> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplateItemRefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normativeDocMeta = const VerificationMeta(
    'normativeDoc',
  );
  @override
  late final GeneratedColumn<String> normativeDoc = GeneratedColumn<String>(
    'normative_doc',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _normativeClauseMeta = const VerificationMeta(
    'normativeClause',
  );
  @override
  late final GeneratedColumn<String> normativeClause = GeneratedColumn<String>(
    'normative_clause',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _normativeTextMeta = const VerificationMeta(
    'normativeText',
  );
  @override
  late final GeneratedColumn<String> normativeText = GeneratedColumn<String>(
    'normative_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    itemId,
    normativeDoc,
    normativeClause,
    normativeText,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_template_item_refs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplateItemRef> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('normative_doc')) {
      context.handle(
        _normativeDocMeta,
        normativeDoc.isAcceptableOrUnknown(
          data['normative_doc']!,
          _normativeDocMeta,
        ),
      );
    }
    if (data.containsKey('normative_clause')) {
      context.handle(
        _normativeClauseMeta,
        normativeClause.isAcceptableOrUnknown(
          data['normative_clause']!,
          _normativeClauseMeta,
        ),
      );
    }
    if (data.containsKey('normative_text')) {
      context.handle(
        _normativeTextMeta,
        normativeText.isAcceptableOrUnknown(
          data['normative_text']!,
          _normativeTextMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedTemplateItemRef map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplateItemRef(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      normativeDoc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normative_doc'],
      ),
      normativeClause: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normative_clause'],
      ),
      normativeText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normative_text'],
      ),
    );
  }

  @override
  $CachedTemplateItemRefsTable createAlias(String alias) {
    return $CachedTemplateItemRefsTable(attachedDatabase, alias);
  }
}

class CachedTemplateItemRef extends DataClass
    implements Insertable<CachedTemplateItemRef> {
  final String id;
  final String userId;
  final String itemId;
  final String? normativeDoc;
  final String? normativeClause;
  final String? normativeText;
  const CachedTemplateItemRef({
    required this.id,
    required this.userId,
    required this.itemId,
    this.normativeDoc,
    this.normativeClause,
    this.normativeText,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || normativeDoc != null) {
      map['normative_doc'] = Variable<String>(normativeDoc);
    }
    if (!nullToAbsent || normativeClause != null) {
      map['normative_clause'] = Variable<String>(normativeClause);
    }
    if (!nullToAbsent || normativeText != null) {
      map['normative_text'] = Variable<String>(normativeText);
    }
    return map;
  }

  CachedTemplateItemRefsCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplateItemRefsCompanion(
      id: Value(id),
      userId: Value(userId),
      itemId: Value(itemId),
      normativeDoc: normativeDoc == null && nullToAbsent
          ? const Value.absent()
          : Value(normativeDoc),
      normativeClause: normativeClause == null && nullToAbsent
          ? const Value.absent()
          : Value(normativeClause),
      normativeText: normativeText == null && nullToAbsent
          ? const Value.absent()
          : Value(normativeText),
    );
  }

  factory CachedTemplateItemRef.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplateItemRef(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      normativeDoc: serializer.fromJson<String?>(json['normativeDoc']),
      normativeClause: serializer.fromJson<String?>(json['normativeClause']),
      normativeText: serializer.fromJson<String?>(json['normativeText']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'itemId': serializer.toJson<String>(itemId),
      'normativeDoc': serializer.toJson<String?>(normativeDoc),
      'normativeClause': serializer.toJson<String?>(normativeClause),
      'normativeText': serializer.toJson<String?>(normativeText),
    };
  }

  CachedTemplateItemRef copyWith({
    String? id,
    String? userId,
    String? itemId,
    Value<String?> normativeDoc = const Value.absent(),
    Value<String?> normativeClause = const Value.absent(),
    Value<String?> normativeText = const Value.absent(),
  }) => CachedTemplateItemRef(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    itemId: itemId ?? this.itemId,
    normativeDoc: normativeDoc.present ? normativeDoc.value : this.normativeDoc,
    normativeClause: normativeClause.present
        ? normativeClause.value
        : this.normativeClause,
    normativeText: normativeText.present
        ? normativeText.value
        : this.normativeText,
  );
  CachedTemplateItemRef copyWithCompanion(
    CachedTemplateItemRefsCompanion data,
  ) {
    return CachedTemplateItemRef(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      normativeDoc: data.normativeDoc.present
          ? data.normativeDoc.value
          : this.normativeDoc,
      normativeClause: data.normativeClause.present
          ? data.normativeClause.value
          : this.normativeClause,
      normativeText: data.normativeText.present
          ? data.normativeText.value
          : this.normativeText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemRef(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('itemId: $itemId, ')
          ..write('normativeDoc: $normativeDoc, ')
          ..write('normativeClause: $normativeClause, ')
          ..write('normativeText: $normativeText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    itemId,
    normativeDoc,
    normativeClause,
    normativeText,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplateItemRef &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.itemId == this.itemId &&
          other.normativeDoc == this.normativeDoc &&
          other.normativeClause == this.normativeClause &&
          other.normativeText == this.normativeText);
}

class CachedTemplateItemRefsCompanion
    extends UpdateCompanion<CachedTemplateItemRef> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> itemId;
  final Value<String?> normativeDoc;
  final Value<String?> normativeClause;
  final Value<String?> normativeText;
  final Value<int> rowid;
  const CachedTemplateItemRefsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.normativeDoc = const Value.absent(),
    this.normativeClause = const Value.absent(),
    this.normativeText = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplateItemRefsCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String itemId,
    this.normativeDoc = const Value.absent(),
    this.normativeClause = const Value.absent(),
    this.normativeText = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId);
  static Insertable<CachedTemplateItemRef> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? itemId,
    Expression<String>? normativeDoc,
    Expression<String>? normativeClause,
    Expression<String>? normativeText,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (itemId != null) 'item_id': itemId,
      if (normativeDoc != null) 'normative_doc': normativeDoc,
      if (normativeClause != null) 'normative_clause': normativeClause,
      if (normativeText != null) 'normative_text': normativeText,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplateItemRefsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? itemId,
    Value<String?>? normativeDoc,
    Value<String?>? normativeClause,
    Value<String?>? normativeText,
    Value<int>? rowid,
  }) {
    return CachedTemplateItemRefsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemId: itemId ?? this.itemId,
      normativeDoc: normativeDoc ?? this.normativeDoc,
      normativeClause: normativeClause ?? this.normativeClause,
      normativeText: normativeText ?? this.normativeText,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (normativeDoc.present) {
      map['normative_doc'] = Variable<String>(normativeDoc.value);
    }
    if (normativeClause.present) {
      map['normative_clause'] = Variable<String>(normativeClause.value);
    }
    if (normativeText.present) {
      map['normative_text'] = Variable<String>(normativeText.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemRefsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('itemId: $itemId, ')
          ..write('normativeDoc: $normativeDoc, ')
          ..write('normativeClause: $normativeClause, ')
          ..write('normativeText: $normativeText, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplateItemEstimatesTable extends CachedTemplateItemEstimates
    with
        TableInfo<
          $CachedTemplateItemEstimatesTable,
          CachedTemplateItemEstimate
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplateItemEstimatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _estimatedSecondsMeta = const VerificationMeta(
    'estimatedSeconds',
  );
  @override
  late final GeneratedColumn<int> estimatedSeconds = GeneratedColumn<int>(
    'estimated_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(15),
  );
  static const VerificationMeta _weightMeta = const VerificationMeta('weight');
  @override
  late final GeneratedColumn<double> weight = GeneratedColumn<double>(
    'weight',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemId,
    userId,
    estimatedSeconds,
    weight,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_template_item_estimates';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplateItemEstimate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('estimated_seconds')) {
      context.handle(
        _estimatedSecondsMeta,
        estimatedSeconds.isAcceptableOrUnknown(
          data['estimated_seconds']!,
          _estimatedSecondsMeta,
        ),
      );
    }
    if (data.containsKey('weight')) {
      context.handle(
        _weightMeta,
        weight.isAcceptableOrUnknown(data['weight']!, _weightMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  CachedTemplateItemEstimate map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplateItemEstimate(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      estimatedSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_seconds'],
      )!,
      weight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight'],
      )!,
    );
  }

  @override
  $CachedTemplateItemEstimatesTable createAlias(String alias) {
    return $CachedTemplateItemEstimatesTable(attachedDatabase, alias);
  }
}

class CachedTemplateItemEstimate extends DataClass
    implements Insertable<CachedTemplateItemEstimate> {
  final String itemId;
  final String userId;
  final int estimatedSeconds;
  final double weight;
  const CachedTemplateItemEstimate({
    required this.itemId,
    required this.userId,
    required this.estimatedSeconds,
    required this.weight,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['user_id'] = Variable<String>(userId);
    map['estimated_seconds'] = Variable<int>(estimatedSeconds);
    map['weight'] = Variable<double>(weight);
    return map;
  }

  CachedTemplateItemEstimatesCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplateItemEstimatesCompanion(
      itemId: Value(itemId),
      userId: Value(userId),
      estimatedSeconds: Value(estimatedSeconds),
      weight: Value(weight),
    );
  }

  factory CachedTemplateItemEstimate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplateItemEstimate(
      itemId: serializer.fromJson<String>(json['itemId']),
      userId: serializer.fromJson<String>(json['userId']),
      estimatedSeconds: serializer.fromJson<int>(json['estimatedSeconds']),
      weight: serializer.fromJson<double>(json['weight']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'userId': serializer.toJson<String>(userId),
      'estimatedSeconds': serializer.toJson<int>(estimatedSeconds),
      'weight': serializer.toJson<double>(weight),
    };
  }

  CachedTemplateItemEstimate copyWith({
    String? itemId,
    String? userId,
    int? estimatedSeconds,
    double? weight,
  }) => CachedTemplateItemEstimate(
    itemId: itemId ?? this.itemId,
    userId: userId ?? this.userId,
    estimatedSeconds: estimatedSeconds ?? this.estimatedSeconds,
    weight: weight ?? this.weight,
  );
  CachedTemplateItemEstimate copyWithCompanion(
    CachedTemplateItemEstimatesCompanion data,
  ) {
    return CachedTemplateItemEstimate(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      userId: data.userId.present ? data.userId.value : this.userId,
      estimatedSeconds: data.estimatedSeconds.present
          ? data.estimatedSeconds.value
          : this.estimatedSeconds,
      weight: data.weight.present ? data.weight.value : this.weight,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemEstimate(')
          ..write('itemId: $itemId, ')
          ..write('userId: $userId, ')
          ..write('estimatedSeconds: $estimatedSeconds, ')
          ..write('weight: $weight')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, userId, estimatedSeconds, weight);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplateItemEstimate &&
          other.itemId == this.itemId &&
          other.userId == this.userId &&
          other.estimatedSeconds == this.estimatedSeconds &&
          other.weight == this.weight);
}

class CachedTemplateItemEstimatesCompanion
    extends UpdateCompanion<CachedTemplateItemEstimate> {
  final Value<String> itemId;
  final Value<String> userId;
  final Value<int> estimatedSeconds;
  final Value<double> weight;
  final Value<int> rowid;
  const CachedTemplateItemEstimatesCompanion({
    this.itemId = const Value.absent(),
    this.userId = const Value.absent(),
    this.estimatedSeconds = const Value.absent(),
    this.weight = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplateItemEstimatesCompanion.insert({
    required String itemId,
    this.userId = const Value.absent(),
    this.estimatedSeconds = const Value.absent(),
    this.weight = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId);
  static Insertable<CachedTemplateItemEstimate> custom({
    Expression<String>? itemId,
    Expression<String>? userId,
    Expression<int>? estimatedSeconds,
    Expression<double>? weight,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (userId != null) 'user_id': userId,
      if (estimatedSeconds != null) 'estimated_seconds': estimatedSeconds,
      if (weight != null) 'weight': weight,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplateItemEstimatesCompanion copyWith({
    Value<String>? itemId,
    Value<String>? userId,
    Value<int>? estimatedSeconds,
    Value<double>? weight,
    Value<int>? rowid,
  }) {
    return CachedTemplateItemEstimatesCompanion(
      itemId: itemId ?? this.itemId,
      userId: userId ?? this.userId,
      estimatedSeconds: estimatedSeconds ?? this.estimatedSeconds,
      weight: weight ?? this.weight,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (estimatedSeconds.present) {
      map['estimated_seconds'] = Variable<int>(estimatedSeconds.value);
    }
    if (weight.present) {
      map['weight'] = Variable<double>(weight.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateItemEstimatesCompanion(')
          ..write('itemId: $itemId, ')
          ..write('userId: $userId, ')
          ..write('estimatedSeconds: $estimatedSeconds, ')
          ..write('weight: $weight, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTemplateDependenciesTable extends CachedTemplateDependencies
    with TableInfo<$CachedTemplateDependenciesTable, CachedTemplateDependency> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTemplateDependenciesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggerItemIdMeta = const VerificationMeta(
    'triggerItemId',
  );
  @override
  late final GeneratedColumn<String> triggerItemId = GeneratedColumn<String>(
    'trigger_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dependentItemIdMeta = const VerificationMeta(
    'dependentItemId',
  );
  @override
  late final GeneratedColumn<String> dependentItemId = GeneratedColumn<String>(
    'dependent_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggerStatusMeta = const VerificationMeta(
    'triggerStatus',
  );
  @override
  late final GeneratedColumn<String> triggerStatus = GeneratedColumn<String>(
    'trigger_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('fail'),
  );
  static const VerificationMeta _autoStatusMeta = const VerificationMeta(
    'autoStatus',
  );
  @override
  late final GeneratedColumn<String> autoStatus = GeneratedColumn<String>(
    'auto_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _autoNaSubtypeMeta = const VerificationMeta(
    'autoNaSubtype',
  );
  @override
  late final GeneratedColumn<String> autoNaSubtype = GeneratedColumn<String>(
    'auto_na_subtype',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    templateId,
    triggerItemId,
    dependentItemId,
    triggerStatus,
    autoStatus,
    autoNaSubtype,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_template_dependencies';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTemplateDependency> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('trigger_item_id')) {
      context.handle(
        _triggerItemIdMeta,
        triggerItemId.isAcceptableOrUnknown(
          data['trigger_item_id']!,
          _triggerItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggerItemIdMeta);
    }
    if (data.containsKey('dependent_item_id')) {
      context.handle(
        _dependentItemIdMeta,
        dependentItemId.isAcceptableOrUnknown(
          data['dependent_item_id']!,
          _dependentItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dependentItemIdMeta);
    }
    if (data.containsKey('trigger_status')) {
      context.handle(
        _triggerStatusMeta,
        triggerStatus.isAcceptableOrUnknown(
          data['trigger_status']!,
          _triggerStatusMeta,
        ),
      );
    }
    if (data.containsKey('auto_status')) {
      context.handle(
        _autoStatusMeta,
        autoStatus.isAcceptableOrUnknown(data['auto_status']!, _autoStatusMeta),
      );
    } else if (isInserting) {
      context.missing(_autoStatusMeta);
    }
    if (data.containsKey('auto_na_subtype')) {
      context.handle(
        _autoNaSubtypeMeta,
        autoNaSubtype.isAcceptableOrUnknown(
          data['auto_na_subtype']!,
          _autoNaSubtypeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedTemplateDependency map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTemplateDependency(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      triggerItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_item_id'],
      )!,
      dependentItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dependent_item_id'],
      )!,
      triggerStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_status'],
      )!,
      autoStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auto_status'],
      )!,
      autoNaSubtype: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auto_na_subtype'],
      ),
    );
  }

  @override
  $CachedTemplateDependenciesTable createAlias(String alias) {
    return $CachedTemplateDependenciesTable(attachedDatabase, alias);
  }
}

class CachedTemplateDependency extends DataClass
    implements Insertable<CachedTemplateDependency> {
  final String id;
  final String userId;
  final String templateId;
  final String triggerItemId;
  final String dependentItemId;
  final String triggerStatus;
  final String autoStatus;
  final String? autoNaSubtype;
  const CachedTemplateDependency({
    required this.id,
    required this.userId,
    required this.templateId,
    required this.triggerItemId,
    required this.dependentItemId,
    required this.triggerStatus,
    required this.autoStatus,
    this.autoNaSubtype,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['template_id'] = Variable<String>(templateId);
    map['trigger_item_id'] = Variable<String>(triggerItemId);
    map['dependent_item_id'] = Variable<String>(dependentItemId);
    map['trigger_status'] = Variable<String>(triggerStatus);
    map['auto_status'] = Variable<String>(autoStatus);
    if (!nullToAbsent || autoNaSubtype != null) {
      map['auto_na_subtype'] = Variable<String>(autoNaSubtype);
    }
    return map;
  }

  CachedTemplateDependenciesCompanion toCompanion(bool nullToAbsent) {
    return CachedTemplateDependenciesCompanion(
      id: Value(id),
      userId: Value(userId),
      templateId: Value(templateId),
      triggerItemId: Value(triggerItemId),
      dependentItemId: Value(dependentItemId),
      triggerStatus: Value(triggerStatus),
      autoStatus: Value(autoStatus),
      autoNaSubtype: autoNaSubtype == null && nullToAbsent
          ? const Value.absent()
          : Value(autoNaSubtype),
    );
  }

  factory CachedTemplateDependency.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTemplateDependency(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      templateId: serializer.fromJson<String>(json['templateId']),
      triggerItemId: serializer.fromJson<String>(json['triggerItemId']),
      dependentItemId: serializer.fromJson<String>(json['dependentItemId']),
      triggerStatus: serializer.fromJson<String>(json['triggerStatus']),
      autoStatus: serializer.fromJson<String>(json['autoStatus']),
      autoNaSubtype: serializer.fromJson<String?>(json['autoNaSubtype']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'templateId': serializer.toJson<String>(templateId),
      'triggerItemId': serializer.toJson<String>(triggerItemId),
      'dependentItemId': serializer.toJson<String>(dependentItemId),
      'triggerStatus': serializer.toJson<String>(triggerStatus),
      'autoStatus': serializer.toJson<String>(autoStatus),
      'autoNaSubtype': serializer.toJson<String?>(autoNaSubtype),
    };
  }

  CachedTemplateDependency copyWith({
    String? id,
    String? userId,
    String? templateId,
    String? triggerItemId,
    String? dependentItemId,
    String? triggerStatus,
    String? autoStatus,
    Value<String?> autoNaSubtype = const Value.absent(),
  }) => CachedTemplateDependency(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    templateId: templateId ?? this.templateId,
    triggerItemId: triggerItemId ?? this.triggerItemId,
    dependentItemId: dependentItemId ?? this.dependentItemId,
    triggerStatus: triggerStatus ?? this.triggerStatus,
    autoStatus: autoStatus ?? this.autoStatus,
    autoNaSubtype: autoNaSubtype.present
        ? autoNaSubtype.value
        : this.autoNaSubtype,
  );
  CachedTemplateDependency copyWithCompanion(
    CachedTemplateDependenciesCompanion data,
  ) {
    return CachedTemplateDependency(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      triggerItemId: data.triggerItemId.present
          ? data.triggerItemId.value
          : this.triggerItemId,
      dependentItemId: data.dependentItemId.present
          ? data.dependentItemId.value
          : this.dependentItemId,
      triggerStatus: data.triggerStatus.present
          ? data.triggerStatus.value
          : this.triggerStatus,
      autoStatus: data.autoStatus.present
          ? data.autoStatus.value
          : this.autoStatus,
      autoNaSubtype: data.autoNaSubtype.present
          ? data.autoNaSubtype.value
          : this.autoNaSubtype,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateDependency(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('templateId: $templateId, ')
          ..write('triggerItemId: $triggerItemId, ')
          ..write('dependentItemId: $dependentItemId, ')
          ..write('triggerStatus: $triggerStatus, ')
          ..write('autoStatus: $autoStatus, ')
          ..write('autoNaSubtype: $autoNaSubtype')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    templateId,
    triggerItemId,
    dependentItemId,
    triggerStatus,
    autoStatus,
    autoNaSubtype,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTemplateDependency &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.templateId == this.templateId &&
          other.triggerItemId == this.triggerItemId &&
          other.dependentItemId == this.dependentItemId &&
          other.triggerStatus == this.triggerStatus &&
          other.autoStatus == this.autoStatus &&
          other.autoNaSubtype == this.autoNaSubtype);
}

class CachedTemplateDependenciesCompanion
    extends UpdateCompanion<CachedTemplateDependency> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> templateId;
  final Value<String> triggerItemId;
  final Value<String> dependentItemId;
  final Value<String> triggerStatus;
  final Value<String> autoStatus;
  final Value<String?> autoNaSubtype;
  final Value<int> rowid;
  const CachedTemplateDependenciesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.triggerItemId = const Value.absent(),
    this.dependentItemId = const Value.absent(),
    this.triggerStatus = const Value.absent(),
    this.autoStatus = const Value.absent(),
    this.autoNaSubtype = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTemplateDependenciesCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String templateId,
    required String triggerItemId,
    required String dependentItemId,
    this.triggerStatus = const Value.absent(),
    required String autoStatus,
    this.autoNaSubtype = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       templateId = Value(templateId),
       triggerItemId = Value(triggerItemId),
       dependentItemId = Value(dependentItemId),
       autoStatus = Value(autoStatus);
  static Insertable<CachedTemplateDependency> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? templateId,
    Expression<String>? triggerItemId,
    Expression<String>? dependentItemId,
    Expression<String>? triggerStatus,
    Expression<String>? autoStatus,
    Expression<String>? autoNaSubtype,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (templateId != null) 'template_id': templateId,
      if (triggerItemId != null) 'trigger_item_id': triggerItemId,
      if (dependentItemId != null) 'dependent_item_id': dependentItemId,
      if (triggerStatus != null) 'trigger_status': triggerStatus,
      if (autoStatus != null) 'auto_status': autoStatus,
      if (autoNaSubtype != null) 'auto_na_subtype': autoNaSubtype,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTemplateDependenciesCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? templateId,
    Value<String>? triggerItemId,
    Value<String>? dependentItemId,
    Value<String>? triggerStatus,
    Value<String>? autoStatus,
    Value<String?>? autoNaSubtype,
    Value<int>? rowid,
  }) {
    return CachedTemplateDependenciesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      templateId: templateId ?? this.templateId,
      triggerItemId: triggerItemId ?? this.triggerItemId,
      dependentItemId: dependentItemId ?? this.dependentItemId,
      triggerStatus: triggerStatus ?? this.triggerStatus,
      autoStatus: autoStatus ?? this.autoStatus,
      autoNaSubtype: autoNaSubtype ?? this.autoNaSubtype,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (triggerItemId.present) {
      map['trigger_item_id'] = Variable<String>(triggerItemId.value);
    }
    if (dependentItemId.present) {
      map['dependent_item_id'] = Variable<String>(dependentItemId.value);
    }
    if (triggerStatus.present) {
      map['trigger_status'] = Variable<String>(triggerStatus.value);
    }
    if (autoStatus.present) {
      map['auto_status'] = Variable<String>(autoStatus.value);
    }
    if (autoNaSubtype.present) {
      map['auto_na_subtype'] = Variable<String>(autoNaSubtype.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTemplateDependenciesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('templateId: $templateId, ')
          ..write('triggerItemId: $triggerItemId, ')
          ..write('dependentItemId: $dependentItemId, ')
          ..write('triggerStatus: $triggerStatus, ')
          ..write('autoStatus: $autoStatus, ')
          ..write('autoNaSubtype: $autoNaSubtype, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPhotosTable extends CachedPhotos
    with TableInfo<$CachedPhotosTable, CachedPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serverPhotoIdMeta = const VerificationMeta(
    'serverPhotoId',
  );
  @override
  late final GeneratedColumn<String> serverPhotoId = GeneratedColumn<String>(
    'server_photo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _answerIdMeta = const VerificationMeta(
    'answerId',
  );
  @override
  late final GeneratedColumn<String> answerId = GeneratedColumn<String>(
    'answer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerLocalIdMeta = const VerificationMeta(
    'answerLocalId',
  );
  @override
  late final GeneratedColumn<String> answerLocalId = GeneratedColumn<String>(
    'answer_local_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thumbnailPathMeta = const VerificationMeta(
    'thumbnailPath',
  );
  @override
  late final GeneratedColumn<String> thumbnailPath = GeneratedColumn<String>(
    'thumbnail_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverUpdatedAtMeta = const VerificationMeta(
    'serverUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> serverUpdatedAt =
      GeneratedColumn<DateTime>(
        'server_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _downloadedAtMeta = const VerificationMeta(
    'downloadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> downloadedAt = GeneratedColumn<DateTime>(
    'downloaded_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    serverPhotoId,
    userId,
    answerId,
    answerLocalId,
    localPath,
    thumbnailPath,
    fileSize,
    mimeType,
    latitude,
    longitude,
    checksum,
    serverUpdatedAt,
    downloadedAt,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('server_photo_id')) {
      context.handle(
        _serverPhotoIdMeta,
        serverPhotoId.isAcceptableOrUnknown(
          data['server_photo_id']!,
          _serverPhotoIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverPhotoIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('answer_id')) {
      context.handle(
        _answerIdMeta,
        answerId.isAcceptableOrUnknown(data['answer_id']!, _answerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_answerIdMeta);
    }
    if (data.containsKey('answer_local_id')) {
      context.handle(
        _answerLocalIdMeta,
        answerLocalId.isAcceptableOrUnknown(
          data['answer_local_id']!,
          _answerLocalIdMeta,
        ),
      );
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    }
    if (data.containsKey('thumbnail_path')) {
      context.handle(
        _thumbnailPathMeta,
        thumbnailPath.isAcceptableOrUnknown(
          data['thumbnail_path']!,
          _thumbnailPathMeta,
        ),
      );
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    }
    if (data.containsKey('server_updated_at')) {
      context.handle(
        _serverUpdatedAtMeta,
        serverUpdatedAt.isAcceptableOrUnknown(
          data['server_updated_at']!,
          _serverUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('downloaded_at')) {
      context.handle(
        _downloadedAtMeta,
        downloadedAt.isAcceptableOrUnknown(
          data['downloaded_at']!,
          _downloadedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {serverPhotoId};
  @override
  CachedPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPhoto(
      serverPhotoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_photo_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      answerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_id'],
      )!,
      answerLocalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_local_id'],
      ),
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      ),
      thumbnailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_path'],
      ),
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      ),
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      ),
      serverUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}server_updated_at'],
      ),
      downloadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}downloaded_at'],
      ),
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $CachedPhotosTable createAlias(String alias) {
    return $CachedPhotosTable(attachedDatabase, alias);
  }
}

class CachedPhoto extends DataClass implements Insertable<CachedPhoto> {
  final String serverPhotoId;
  final String userId;
  final String answerId;
  final String? answerLocalId;
  final String? localPath;
  final String? thumbnailPath;
  final int? fileSize;
  final String? mimeType;
  final double? latitude;
  final double? longitude;
  final String? checksum;
  final DateTime? serverUpdatedAt;
  final DateTime? downloadedAt;
  final bool isDeleted;
  const CachedPhoto({
    required this.serverPhotoId,
    required this.userId,
    required this.answerId,
    this.answerLocalId,
    this.localPath,
    this.thumbnailPath,
    this.fileSize,
    this.mimeType,
    this.latitude,
    this.longitude,
    this.checksum,
    this.serverUpdatedAt,
    this.downloadedAt,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['server_photo_id'] = Variable<String>(serverPhotoId);
    map['user_id'] = Variable<String>(userId);
    map['answer_id'] = Variable<String>(answerId);
    if (!nullToAbsent || answerLocalId != null) {
      map['answer_local_id'] = Variable<String>(answerLocalId);
    }
    if (!nullToAbsent || localPath != null) {
      map['local_path'] = Variable<String>(localPath);
    }
    if (!nullToAbsent || thumbnailPath != null) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath);
    }
    if (!nullToAbsent || fileSize != null) {
      map['file_size'] = Variable<int>(fileSize);
    }
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || checksum != null) {
      map['checksum'] = Variable<String>(checksum);
    }
    if (!nullToAbsent || serverUpdatedAt != null) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt);
    }
    if (!nullToAbsent || downloadedAt != null) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt);
    }
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  CachedPhotosCompanion toCompanion(bool nullToAbsent) {
    return CachedPhotosCompanion(
      serverPhotoId: Value(serverPhotoId),
      userId: Value(userId),
      answerId: Value(answerId),
      answerLocalId: answerLocalId == null && nullToAbsent
          ? const Value.absent()
          : Value(answerLocalId),
      localPath: localPath == null && nullToAbsent
          ? const Value.absent()
          : Value(localPath),
      thumbnailPath: thumbnailPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailPath),
      fileSize: fileSize == null && nullToAbsent
          ? const Value.absent()
          : Value(fileSize),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      checksum: checksum == null && nullToAbsent
          ? const Value.absent()
          : Value(checksum),
      serverUpdatedAt: serverUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(serverUpdatedAt),
      downloadedAt: downloadedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(downloadedAt),
      isDeleted: Value(isDeleted),
    );
  }

  factory CachedPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPhoto(
      serverPhotoId: serializer.fromJson<String>(json['serverPhotoId']),
      userId: serializer.fromJson<String>(json['userId']),
      answerId: serializer.fromJson<String>(json['answerId']),
      answerLocalId: serializer.fromJson<String?>(json['answerLocalId']),
      localPath: serializer.fromJson<String?>(json['localPath']),
      thumbnailPath: serializer.fromJson<String?>(json['thumbnailPath']),
      fileSize: serializer.fromJson<int?>(json['fileSize']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      checksum: serializer.fromJson<String?>(json['checksum']),
      serverUpdatedAt: serializer.fromJson<DateTime?>(json['serverUpdatedAt']),
      downloadedAt: serializer.fromJson<DateTime?>(json['downloadedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'serverPhotoId': serializer.toJson<String>(serverPhotoId),
      'userId': serializer.toJson<String>(userId),
      'answerId': serializer.toJson<String>(answerId),
      'answerLocalId': serializer.toJson<String?>(answerLocalId),
      'localPath': serializer.toJson<String?>(localPath),
      'thumbnailPath': serializer.toJson<String?>(thumbnailPath),
      'fileSize': serializer.toJson<int?>(fileSize),
      'mimeType': serializer.toJson<String?>(mimeType),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'checksum': serializer.toJson<String?>(checksum),
      'serverUpdatedAt': serializer.toJson<DateTime?>(serverUpdatedAt),
      'downloadedAt': serializer.toJson<DateTime?>(downloadedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
    };
  }

  CachedPhoto copyWith({
    String? serverPhotoId,
    String? userId,
    String? answerId,
    Value<String?> answerLocalId = const Value.absent(),
    Value<String?> localPath = const Value.absent(),
    Value<String?> thumbnailPath = const Value.absent(),
    Value<int?> fileSize = const Value.absent(),
    Value<String?> mimeType = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> checksum = const Value.absent(),
    Value<DateTime?> serverUpdatedAt = const Value.absent(),
    Value<DateTime?> downloadedAt = const Value.absent(),
    bool? isDeleted,
  }) => CachedPhoto(
    serverPhotoId: serverPhotoId ?? this.serverPhotoId,
    userId: userId ?? this.userId,
    answerId: answerId ?? this.answerId,
    answerLocalId: answerLocalId.present
        ? answerLocalId.value
        : this.answerLocalId,
    localPath: localPath.present ? localPath.value : this.localPath,
    thumbnailPath: thumbnailPath.present
        ? thumbnailPath.value
        : this.thumbnailPath,
    fileSize: fileSize.present ? fileSize.value : this.fileSize,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    checksum: checksum.present ? checksum.value : this.checksum,
    serverUpdatedAt: serverUpdatedAt.present
        ? serverUpdatedAt.value
        : this.serverUpdatedAt,
    downloadedAt: downloadedAt.present ? downloadedAt.value : this.downloadedAt,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  CachedPhoto copyWithCompanion(CachedPhotosCompanion data) {
    return CachedPhoto(
      serverPhotoId: data.serverPhotoId.present
          ? data.serverPhotoId.value
          : this.serverPhotoId,
      userId: data.userId.present ? data.userId.value : this.userId,
      answerId: data.answerId.present ? data.answerId.value : this.answerId,
      answerLocalId: data.answerLocalId.present
          ? data.answerLocalId.value
          : this.answerLocalId,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      thumbnailPath: data.thumbnailPath.present
          ? data.thumbnailPath.value
          : this.thumbnailPath,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      serverUpdatedAt: data.serverUpdatedAt.present
          ? data.serverUpdatedAt.value
          : this.serverUpdatedAt,
      downloadedAt: data.downloadedAt.present
          ? data.downloadedAt.value
          : this.downloadedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPhoto(')
          ..write('serverPhotoId: $serverPhotoId, ')
          ..write('userId: $userId, ')
          ..write('answerId: $answerId, ')
          ..write('answerLocalId: $answerLocalId, ')
          ..write('localPath: $localPath, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('fileSize: $fileSize, ')
          ..write('mimeType: $mimeType, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('checksum: $checksum, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    serverPhotoId,
    userId,
    answerId,
    answerLocalId,
    localPath,
    thumbnailPath,
    fileSize,
    mimeType,
    latitude,
    longitude,
    checksum,
    serverUpdatedAt,
    downloadedAt,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPhoto &&
          other.serverPhotoId == this.serverPhotoId &&
          other.userId == this.userId &&
          other.answerId == this.answerId &&
          other.answerLocalId == this.answerLocalId &&
          other.localPath == this.localPath &&
          other.thumbnailPath == this.thumbnailPath &&
          other.fileSize == this.fileSize &&
          other.mimeType == this.mimeType &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.checksum == this.checksum &&
          other.serverUpdatedAt == this.serverUpdatedAt &&
          other.downloadedAt == this.downloadedAt &&
          other.isDeleted == this.isDeleted);
}

class CachedPhotosCompanion extends UpdateCompanion<CachedPhoto> {
  final Value<String> serverPhotoId;
  final Value<String> userId;
  final Value<String> answerId;
  final Value<String?> answerLocalId;
  final Value<String?> localPath;
  final Value<String?> thumbnailPath;
  final Value<int?> fileSize;
  final Value<String?> mimeType;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> checksum;
  final Value<DateTime?> serverUpdatedAt;
  final Value<DateTime?> downloadedAt;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const CachedPhotosCompanion({
    this.serverPhotoId = const Value.absent(),
    this.userId = const Value.absent(),
    this.answerId = const Value.absent(),
    this.answerLocalId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.checksum = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPhotosCompanion.insert({
    required String serverPhotoId,
    this.userId = const Value.absent(),
    required String answerId,
    this.answerLocalId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.checksum = const Value.absent(),
    this.serverUpdatedAt = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : serverPhotoId = Value(serverPhotoId),
       answerId = Value(answerId);
  static Insertable<CachedPhoto> custom({
    Expression<String>? serverPhotoId,
    Expression<String>? userId,
    Expression<String>? answerId,
    Expression<String>? answerLocalId,
    Expression<String>? localPath,
    Expression<String>? thumbnailPath,
    Expression<int>? fileSize,
    Expression<String>? mimeType,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? checksum,
    Expression<DateTime>? serverUpdatedAt,
    Expression<DateTime>? downloadedAt,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (serverPhotoId != null) 'server_photo_id': serverPhotoId,
      if (userId != null) 'user_id': userId,
      if (answerId != null) 'answer_id': answerId,
      if (answerLocalId != null) 'answer_local_id': answerLocalId,
      if (localPath != null) 'local_path': localPath,
      if (thumbnailPath != null) 'thumbnail_path': thumbnailPath,
      if (fileSize != null) 'file_size': fileSize,
      if (mimeType != null) 'mime_type': mimeType,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (checksum != null) 'checksum': checksum,
      if (serverUpdatedAt != null) 'server_updated_at': serverUpdatedAt,
      if (downloadedAt != null) 'downloaded_at': downloadedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPhotosCompanion copyWith({
    Value<String>? serverPhotoId,
    Value<String>? userId,
    Value<String>? answerId,
    Value<String?>? answerLocalId,
    Value<String?>? localPath,
    Value<String?>? thumbnailPath,
    Value<int?>? fileSize,
    Value<String?>? mimeType,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? checksum,
    Value<DateTime?>? serverUpdatedAt,
    Value<DateTime?>? downloadedAt,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return CachedPhotosCompanion(
      serverPhotoId: serverPhotoId ?? this.serverPhotoId,
      userId: userId ?? this.userId,
      answerId: answerId ?? this.answerId,
      answerLocalId: answerLocalId ?? this.answerLocalId,
      localPath: localPath ?? this.localPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      checksum: checksum ?? this.checksum,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (serverPhotoId.present) {
      map['server_photo_id'] = Variable<String>(serverPhotoId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (answerId.present) {
      map['answer_id'] = Variable<String>(answerId.value);
    }
    if (answerLocalId.present) {
      map['answer_local_id'] = Variable<String>(answerLocalId.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (thumbnailPath.present) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (serverUpdatedAt.present) {
      map['server_updated_at'] = Variable<DateTime>(serverUpdatedAt.value);
    }
    if (downloadedAt.present) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPhotosCompanion(')
          ..write('serverPhotoId: $serverPhotoId, ')
          ..write('userId: $userId, ')
          ..write('answerId: $answerId, ')
          ..write('answerLocalId: $answerLocalId, ')
          ..write('localPath: $localPath, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('fileSize: $fileSize, ')
          ..write('mimeType: $mimeType, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('checksum: $checksum, ')
          ..write('serverUpdatedAt: $serverUpdatedAt, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalIdMapTable extends LocalIdMap
    with TableInfo<$LocalIdMapTable, LocalIdMapData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalIdMapTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    userId,
    entityType,
    serverId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_id_map';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalIdMapData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  LocalIdMapData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalIdMapData(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalIdMapTable createAlias(String alias) {
    return $LocalIdMapTable(attachedDatabase, alias);
  }
}

class LocalIdMapData extends DataClass implements Insertable<LocalIdMapData> {
  final String localId;
  final String userId;
  final String entityType;
  final String serverId;
  final DateTime updatedAt;
  const LocalIdMapData({
    required this.localId,
    required this.userId,
    required this.entityType,
    required this.serverId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    map['user_id'] = Variable<String>(userId);
    map['entity_type'] = Variable<String>(entityType);
    map['server_id'] = Variable<String>(serverId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalIdMapCompanion toCompanion(bool nullToAbsent) {
    return LocalIdMapCompanion(
      localId: Value(localId),
      userId: Value(userId),
      entityType: Value(entityType),
      serverId: Value(serverId),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalIdMapData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalIdMapData(
      localId: serializer.fromJson<String>(json['localId']),
      userId: serializer.fromJson<String>(json['userId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      serverId: serializer.fromJson<String>(json['serverId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'userId': serializer.toJson<String>(userId),
      'entityType': serializer.toJson<String>(entityType),
      'serverId': serializer.toJson<String>(serverId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalIdMapData copyWith({
    String? localId,
    String? userId,
    String? entityType,
    String? serverId,
    DateTime? updatedAt,
  }) => LocalIdMapData(
    localId: localId ?? this.localId,
    userId: userId ?? this.userId,
    entityType: entityType ?? this.entityType,
    serverId: serverId ?? this.serverId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalIdMapData copyWithCompanion(LocalIdMapCompanion data) {
    return LocalIdMapData(
      localId: data.localId.present ? data.localId.value : this.localId,
      userId: data.userId.present ? data.userId.value : this.userId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalIdMapData(')
          ..write('localId: $localId, ')
          ..write('userId: $userId, ')
          ..write('entityType: $entityType, ')
          ..write('serverId: $serverId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(localId, userId, entityType, serverId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalIdMapData &&
          other.localId == this.localId &&
          other.userId == this.userId &&
          other.entityType == this.entityType &&
          other.serverId == this.serverId &&
          other.updatedAt == this.updatedAt);
}

class LocalIdMapCompanion extends UpdateCompanion<LocalIdMapData> {
  final Value<String> localId;
  final Value<String> userId;
  final Value<String> entityType;
  final Value<String> serverId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalIdMapCompanion({
    this.localId = const Value.absent(),
    this.userId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.serverId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalIdMapCompanion.insert({
    required String localId,
    this.userId = const Value.absent(),
    required String entityType,
    required String serverId,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       entityType = Value(entityType),
       serverId = Value(serverId),
       updatedAt = Value(updatedAt);
  static Insertable<LocalIdMapData> custom({
    Expression<String>? localId,
    Expression<String>? userId,
    Expression<String>? entityType,
    Expression<String>? serverId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (userId != null) 'user_id': userId,
      if (entityType != null) 'entity_type': entityType,
      if (serverId != null) 'server_id': serverId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalIdMapCompanion copyWith({
    Value<String>? localId,
    Value<String>? userId,
    Value<String>? entityType,
    Value<String>? serverId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalIdMapCompanion(
      localId: localId ?? this.localId,
      userId: userId ?? this.userId,
      entityType: entityType ?? this.entityType,
      serverId: serverId ?? this.serverId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalIdMapCompanion(')
          ..write('localId: $localId, ')
          ..write('userId: $userId, ')
          ..write('entityType: $entityType, ')
          ..write('serverId: $serverId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetaTable extends SyncMeta
    with TableInfo<$SyncMetaTable, SyncMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSyncAtMeta = const VerificationMeta(
    'lastSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncAt = GeneratedColumn<DateTime>(
    'last_sync_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastServerVersionMeta = const VerificationMeta(
    'lastServerVersion',
  );
  @override
  late final GeneratedColumn<String> lastServerVersion =
      GeneratedColumn<String>(
        'last_server_version',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _serverTimeMeta = const VerificationMeta(
    'serverTime',
  );
  @override
  late final GeneratedColumn<String> serverTime = GeneratedColumn<String>(
    'server_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bootstrapCompletedAtMeta =
      const VerificationMeta('bootstrapCompletedAt');
  @override
  late final GeneratedColumn<DateTime> bootstrapCompletedAt =
      GeneratedColumn<DateTime>(
        'bootstrap_completed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    lastSyncAt,
    lastServerVersion,
    serverTime,
    bootstrapCompletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('last_sync_at')) {
      context.handle(
        _lastSyncAtMeta,
        lastSyncAt.isAcceptableOrUnknown(
          data['last_sync_at']!,
          _lastSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('last_server_version')) {
      context.handle(
        _lastServerVersionMeta,
        lastServerVersion.isAcceptableOrUnknown(
          data['last_server_version']!,
          _lastServerVersionMeta,
        ),
      );
    }
    if (data.containsKey('server_time')) {
      context.handle(
        _serverTimeMeta,
        serverTime.isAcceptableOrUnknown(data['server_time']!, _serverTimeMeta),
      );
    }
    if (data.containsKey('bootstrap_completed_at')) {
      context.handle(
        _bootstrapCompletedAtMeta,
        bootstrapCompletedAt.isAcceptableOrUnknown(
          data['bootstrap_completed_at']!,
          _bootstrapCompletedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  SyncMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetaData(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      lastSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_sync_at'],
      ),
      lastServerVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_server_version'],
      ),
      serverTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_time'],
      ),
      bootstrapCompletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}bootstrap_completed_at'],
      ),
    );
  }

  @override
  $SyncMetaTable createAlias(String alias) {
    return $SyncMetaTable(attachedDatabase, alias);
  }
}

class SyncMetaData extends DataClass implements Insertable<SyncMetaData> {
  final String userId;
  final DateTime? lastSyncAt;
  final String? lastServerVersion;
  final String? serverTime;
  final DateTime? bootstrapCompletedAt;
  const SyncMetaData({
    required this.userId,
    this.lastSyncAt,
    this.lastServerVersion,
    this.serverTime,
    this.bootstrapCompletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || lastSyncAt != null) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt);
    }
    if (!nullToAbsent || lastServerVersion != null) {
      map['last_server_version'] = Variable<String>(lastServerVersion);
    }
    if (!nullToAbsent || serverTime != null) {
      map['server_time'] = Variable<String>(serverTime);
    }
    if (!nullToAbsent || bootstrapCompletedAt != null) {
      map['bootstrap_completed_at'] = Variable<DateTime>(bootstrapCompletedAt);
    }
    return map;
  }

  SyncMetaCompanion toCompanion(bool nullToAbsent) {
    return SyncMetaCompanion(
      userId: Value(userId),
      lastSyncAt: lastSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncAt),
      lastServerVersion: lastServerVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(lastServerVersion),
      serverTime: serverTime == null && nullToAbsent
          ? const Value.absent()
          : Value(serverTime),
      bootstrapCompletedAt: bootstrapCompletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(bootstrapCompletedAt),
    );
  }

  factory SyncMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetaData(
      userId: serializer.fromJson<String>(json['userId']),
      lastSyncAt: serializer.fromJson<DateTime?>(json['lastSyncAt']),
      lastServerVersion: serializer.fromJson<String?>(
        json['lastServerVersion'],
      ),
      serverTime: serializer.fromJson<String?>(json['serverTime']),
      bootstrapCompletedAt: serializer.fromJson<DateTime?>(
        json['bootstrapCompletedAt'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'lastSyncAt': serializer.toJson<DateTime?>(lastSyncAt),
      'lastServerVersion': serializer.toJson<String?>(lastServerVersion),
      'serverTime': serializer.toJson<String?>(serverTime),
      'bootstrapCompletedAt': serializer.toJson<DateTime?>(
        bootstrapCompletedAt,
      ),
    };
  }

  SyncMetaData copyWith({
    String? userId,
    Value<DateTime?> lastSyncAt = const Value.absent(),
    Value<String?> lastServerVersion = const Value.absent(),
    Value<String?> serverTime = const Value.absent(),
    Value<DateTime?> bootstrapCompletedAt = const Value.absent(),
  }) => SyncMetaData(
    userId: userId ?? this.userId,
    lastSyncAt: lastSyncAt.present ? lastSyncAt.value : this.lastSyncAt,
    lastServerVersion: lastServerVersion.present
        ? lastServerVersion.value
        : this.lastServerVersion,
    serverTime: serverTime.present ? serverTime.value : this.serverTime,
    bootstrapCompletedAt: bootstrapCompletedAt.present
        ? bootstrapCompletedAt.value
        : this.bootstrapCompletedAt,
  );
  SyncMetaData copyWithCompanion(SyncMetaCompanion data) {
    return SyncMetaData(
      userId: data.userId.present ? data.userId.value : this.userId,
      lastSyncAt: data.lastSyncAt.present
          ? data.lastSyncAt.value
          : this.lastSyncAt,
      lastServerVersion: data.lastServerVersion.present
          ? data.lastServerVersion.value
          : this.lastServerVersion,
      serverTime: data.serverTime.present
          ? data.serverTime.value
          : this.serverTime,
      bootstrapCompletedAt: data.bootstrapCompletedAt.present
          ? data.bootstrapCompletedAt.value
          : this.bootstrapCompletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaData(')
          ..write('userId: $userId, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('lastServerVersion: $lastServerVersion, ')
          ..write('serverTime: $serverTime, ')
          ..write('bootstrapCompletedAt: $bootstrapCompletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    lastSyncAt,
    lastServerVersion,
    serverTime,
    bootstrapCompletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetaData &&
          other.userId == this.userId &&
          other.lastSyncAt == this.lastSyncAt &&
          other.lastServerVersion == this.lastServerVersion &&
          other.serverTime == this.serverTime &&
          other.bootstrapCompletedAt == this.bootstrapCompletedAt);
}

class SyncMetaCompanion extends UpdateCompanion<SyncMetaData> {
  final Value<String> userId;
  final Value<DateTime?> lastSyncAt;
  final Value<String?> lastServerVersion;
  final Value<String?> serverTime;
  final Value<DateTime?> bootstrapCompletedAt;
  final Value<int> rowid;
  const SyncMetaCompanion({
    this.userId = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.lastServerVersion = const Value.absent(),
    this.serverTime = const Value.absent(),
    this.bootstrapCompletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetaCompanion.insert({
    required String userId,
    this.lastSyncAt = const Value.absent(),
    this.lastServerVersion = const Value.absent(),
    this.serverTime = const Value.absent(),
    this.bootstrapCompletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : userId = Value(userId);
  static Insertable<SyncMetaData> custom({
    Expression<String>? userId,
    Expression<DateTime>? lastSyncAt,
    Expression<String>? lastServerVersion,
    Expression<String>? serverTime,
    Expression<DateTime>? bootstrapCompletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (lastSyncAt != null) 'last_sync_at': lastSyncAt,
      if (lastServerVersion != null) 'last_server_version': lastServerVersion,
      if (serverTime != null) 'server_time': serverTime,
      if (bootstrapCompletedAt != null)
        'bootstrap_completed_at': bootstrapCompletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetaCompanion copyWith({
    Value<String>? userId,
    Value<DateTime?>? lastSyncAt,
    Value<String?>? lastServerVersion,
    Value<String?>? serverTime,
    Value<DateTime?>? bootstrapCompletedAt,
    Value<int>? rowid,
  }) {
    return SyncMetaCompanion(
      userId: userId ?? this.userId,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastServerVersion: lastServerVersion ?? this.lastServerVersion,
      serverTime: serverTime ?? this.serverTime,
      bootstrapCompletedAt: bootstrapCompletedAt ?? this.bootstrapCompletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (lastSyncAt.present) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt.value);
    }
    if (lastServerVersion.present) {
      map['last_server_version'] = Variable<String>(lastServerVersion.value);
    }
    if (serverTime.present) {
      map['server_time'] = Variable<String>(serverTime.value);
    }
    if (bootstrapCompletedAt.present) {
      map['bootstrap_completed_at'] = Variable<DateTime>(
        bootstrapCompletedAt.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaCompanion(')
          ..write('userId: $userId, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('lastServerVersion: $lastServerVersion, ')
          ..write('serverTime: $serverTime, ')
          ..write('bootstrapCompletedAt: $bootstrapCompletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueTable extends SyncQueue
    with TableInfo<$SyncQueueTable, SyncQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt =
      GeneratedColumn<DateTime>(
        'next_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    entityType,
    entityId,
    operation,
    payloadJson,
    status,
    retryCount,
    nextAttemptAt,
    lastError,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncQueueTable createAlias(String alias) {
    return $SyncQueueTable(attachedDatabase, alias);
  }
}

class SyncQueueData extends DataClass implements Insertable<SyncQueueData> {
  final int id;
  final String userId;

  /// Тип сущности: `answer`, `photo`, `inspection`.
  final String entityType;

  /// Идентификатор сущности (локальный или серверный).
  final String entityId;

  /// Операция: `create`, `update`, `upload`.
  final String operation;

  /// Сериализованные данные для отправки.
  final String payloadJson;

  /// `pending` | `in_progress` | `done` | `failed` | `conflict`.
  final String status;
  final int retryCount;
  final DateTime? nextAttemptAt;
  final String? lastError;
  final DateTime createdAt;
  const SyncQueueData({
    required this.id,
    required this.userId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payloadJson,
    required this.status,
    required this.retryCount,
    this.nextAttemptAt,
    this.lastError,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<String>(userId);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['operation'] = Variable<String>(operation);
    map['payload_json'] = Variable<String>(payloadJson);
    map['status'] = Variable<String>(status);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncQueueCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueCompanion(
      id: Value(id),
      userId: Value(userId),
      entityType: Value(entityType),
      entityId: Value(entityId),
      operation: Value(operation),
      payloadJson: Value(payloadJson),
      status: Value(status),
      retryCount: Value(retryCount),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
    );
  }

  factory SyncQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueData(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<String>(json['operation']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      status: serializer.fromJson<String>(json['status']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<String>(userId),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<String>(operation),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'status': serializer.toJson<String>(status),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncQueueData copyWith({
    int? id,
    String? userId,
    String? entityType,
    String? entityId,
    String? operation,
    String? payloadJson,
    String? status,
    int? retryCount,
    Value<DateTime?> nextAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
  }) => SyncQueueData(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    operation: operation ?? this.operation,
    payloadJson: payloadJson ?? this.payloadJson,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncQueueData copyWithCompanion(SyncQueueCompanion data) {
    return SyncQueueData(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      status: data.status.present ? data.status.value : this.status,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueData(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    entityType,
    entityId,
    operation,
    payloadJson,
    status,
    retryCount,
    nextAttemptAt,
    lastError,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueData &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.payloadJson == this.payloadJson &&
          other.status == this.status &&
          other.retryCount == this.retryCount &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt);
}

class SyncQueueCompanion extends UpdateCompanion<SyncQueueData> {
  final Value<int> id;
  final Value<String> userId;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> operation;
  final Value<String> payloadJson;
  final Value<String> status;
  final Value<int> retryCount;
  final Value<DateTime?> nextAttemptAt;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  const SyncQueueCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncQueueCompanion.insert({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    required String entityType,
    required String entityId,
    required String operation,
    this.payloadJson = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAt,
  }) : entityType = Value(entityType),
       entityId = Value(entityId),
       operation = Value(operation),
       createdAt = Value(createdAt);
  static Insertable<SyncQueueData> custom({
    Expression<int>? id,
    Expression<String>? userId,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<String>? payloadJson,
    Expression<String>? status,
    Expression<int>? retryCount,
    Expression<DateTime>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (status != null) 'status': status,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncQueueCompanion copyWith({
    Value<int>? id,
    Value<String>? userId,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? operation,
    Value<String>? payloadJson,
    Value<String>? status,
    Value<int>? retryCount,
    Value<DateTime?>? nextAttemptAt,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
  }) {
    return SyncQueueCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedOrganizationsTable cachedOrganizations =
      $CachedOrganizationsTable(this);
  late final $CachedEnterprisesTable cachedEnterprises =
      $CachedEnterprisesTable(this);
  late final $CachedDepartmentsTable cachedDepartments =
      $CachedDepartmentsTable(this);
  late final $CachedContractorsTable cachedContractors =
      $CachedContractorsTable(this);
  late final $CachedChecklistTypesTable cachedChecklistTypes =
      $CachedChecklistTypesTable(this);
  late final $CachedInspectionsTable cachedInspections =
      $CachedInspectionsTable(this);
  late final $CachedChecklistsTable cachedChecklists = $CachedChecklistsTable(
    this,
  );
  late final $CachedQuestionsTable cachedQuestions = $CachedQuestionsTable(
    this,
  );
  late final $LocalAnswersTable localAnswers = $LocalAnswersTable(this);
  late final $LocalPhotosTable localPhotos = $LocalPhotosTable(this);
  late final $CachedTemplatesTable cachedTemplates = $CachedTemplatesTable(
    this,
  );
  late final $CachedTemplateSectionsTable cachedTemplateSections =
      $CachedTemplateSectionsTable(this);
  late final $CachedTemplateItemsTable cachedTemplateItems =
      $CachedTemplateItemsTable(this);
  late final $CachedTemplateItemFlagsTable cachedTemplateItemFlags =
      $CachedTemplateItemFlagsTable(this);
  late final $CachedTemplateItemRefsTable cachedTemplateItemRefs =
      $CachedTemplateItemRefsTable(this);
  late final $CachedTemplateItemEstimatesTable cachedTemplateItemEstimates =
      $CachedTemplateItemEstimatesTable(this);
  late final $CachedTemplateDependenciesTable cachedTemplateDependencies =
      $CachedTemplateDependenciesTable(this);
  late final $CachedPhotosTable cachedPhotos = $CachedPhotosTable(this);
  late final $LocalIdMapTable localIdMap = $LocalIdMapTable(this);
  late final $SyncMetaTable syncMeta = $SyncMetaTable(this);
  late final $SyncQueueTable syncQueue = $SyncQueueTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedOrganizations,
    cachedEnterprises,
    cachedDepartments,
    cachedContractors,
    cachedChecklistTypes,
    cachedInspections,
    cachedChecklists,
    cachedQuestions,
    localAnswers,
    localPhotos,
    cachedTemplates,
    cachedTemplateSections,
    cachedTemplateItems,
    cachedTemplateItemFlags,
    cachedTemplateItemRefs,
    cachedTemplateItemEstimates,
    cachedTemplateDependencies,
    cachedPhotos,
    localIdMap,
    syncMeta,
    syncQueue,
  ];
}

typedef $$CachedOrganizationsTableCreateCompanionBuilder =
    CachedOrganizationsCompanion Function({
      required String id,
      required String name,
      Value<bool> isActive,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedOrganizationsTableUpdateCompanionBuilder =
    CachedOrganizationsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedOrganizationsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedOrganizationsTable> {
  $$CachedOrganizationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedOrganizationsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedOrganizationsTable> {
  $$CachedOrganizationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedOrganizationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedOrganizationsTable> {
  $$CachedOrganizationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedOrganizationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedOrganizationsTable,
          CachedOrganization,
          $$CachedOrganizationsTableFilterComposer,
          $$CachedOrganizationsTableOrderingComposer,
          $$CachedOrganizationsTableAnnotationComposer,
          $$CachedOrganizationsTableCreateCompanionBuilder,
          $$CachedOrganizationsTableUpdateCompanionBuilder,
          (
            CachedOrganization,
            BaseReferences<
              _$AppDatabase,
              $CachedOrganizationsTable,
              CachedOrganization
            >,
          ),
          CachedOrganization,
          PrefetchHooks Function()
        > {
  $$CachedOrganizationsTableTableManager(
    _$AppDatabase db,
    $CachedOrganizationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedOrganizationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedOrganizationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedOrganizationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedOrganizationsCompanion(
                id: id,
                name: name,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<bool> isActive = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedOrganizationsCompanion.insert(
                id: id,
                name: name,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedOrganizationsTable, CachedOrganization>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedOrganizationsTable,
                    CachedOrganization
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedOrganizationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedOrganizationsTable,
      CachedOrganization,
      $$CachedOrganizationsTableFilterComposer,
      $$CachedOrganizationsTableOrderingComposer,
      $$CachedOrganizationsTableAnnotationComposer,
      $$CachedOrganizationsTableCreateCompanionBuilder,
      $$CachedOrganizationsTableUpdateCompanionBuilder,
      (
        CachedOrganization,
        BaseReferences<
          _$AppDatabase,
          $CachedOrganizationsTable,
          CachedOrganization
        >,
      ),
      CachedOrganization,
      PrefetchHooks Function()
    >;
typedef $$CachedEnterprisesTableCreateCompanionBuilder =
    CachedEnterprisesCompanion Function({
      required String id,
      required String name,
      Value<String?> address,
      Value<String?> organizationId,
      Value<bool> isActive,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedEnterprisesTableUpdateCompanionBuilder =
    CachedEnterprisesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> address,
      Value<String?> organizationId,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedEnterprisesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedEnterprisesTable> {
  $$CachedEnterprisesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedEnterprisesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedEnterprisesTable> {
  $$CachedEnterprisesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedEnterprisesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedEnterprisesTable> {
  $$CachedEnterprisesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get organizationId => $composableBuilder(
    column: $table.organizationId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedEnterprisesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedEnterprisesTable,
          CachedEnterprise,
          $$CachedEnterprisesTableFilterComposer,
          $$CachedEnterprisesTableOrderingComposer,
          $$CachedEnterprisesTableAnnotationComposer,
          $$CachedEnterprisesTableCreateCompanionBuilder,
          $$CachedEnterprisesTableUpdateCompanionBuilder,
          (
            CachedEnterprise,
            BaseReferences<
              _$AppDatabase,
              $CachedEnterprisesTable,
              CachedEnterprise
            >,
          ),
          CachedEnterprise,
          PrefetchHooks Function()
        > {
  $$CachedEnterprisesTableTableManager(
    _$AppDatabase db,
    $CachedEnterprisesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedEnterprisesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedEnterprisesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedEnterprisesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> organizationId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEnterprisesCompanion(
                id: id,
                name: name,
                address: address,
                organizationId: organizationId,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> address = const Value.absent(),
                Value<String?> organizationId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedEnterprisesCompanion.insert(
                id: id,
                name: name,
                address: address,
                organizationId: organizationId,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedEnterprisesTable, CachedEnterprise>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedEnterprisesTable,
                    CachedEnterprise
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedEnterprisesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedEnterprisesTable,
      CachedEnterprise,
      $$CachedEnterprisesTableFilterComposer,
      $$CachedEnterprisesTableOrderingComposer,
      $$CachedEnterprisesTableAnnotationComposer,
      $$CachedEnterprisesTableCreateCompanionBuilder,
      $$CachedEnterprisesTableUpdateCompanionBuilder,
      (
        CachedEnterprise,
        BaseReferences<
          _$AppDatabase,
          $CachedEnterprisesTable,
          CachedEnterprise
        >,
      ),
      CachedEnterprise,
      PrefetchHooks Function()
    >;
typedef $$CachedDepartmentsTableCreateCompanionBuilder =
    CachedDepartmentsCompanion Function({
      required String id,
      required String name,
      required String enterpriseId,
      Value<String?> parentId,
      Value<int> orderIndex,
      Value<bool> isActive,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedDepartmentsTableUpdateCompanionBuilder =
    CachedDepartmentsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> enterpriseId,
      Value<String?> parentId,
      Value<int> orderIndex,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedDepartmentsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedDepartmentsTable> {
  $$CachedDepartmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedDepartmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedDepartmentsTable> {
  $$CachedDepartmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedDepartmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedDepartmentsTable> {
  $$CachedDepartmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedDepartmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedDepartmentsTable,
          CachedDepartment,
          $$CachedDepartmentsTableFilterComposer,
          $$CachedDepartmentsTableOrderingComposer,
          $$CachedDepartmentsTableAnnotationComposer,
          $$CachedDepartmentsTableCreateCompanionBuilder,
          $$CachedDepartmentsTableUpdateCompanionBuilder,
          (
            CachedDepartment,
            BaseReferences<
              _$AppDatabase,
              $CachedDepartmentsTable,
              CachedDepartment
            >,
          ),
          CachedDepartment,
          PrefetchHooks Function()
        > {
  $$CachedDepartmentsTableTableManager(
    _$AppDatabase db,
    $CachedDepartmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedDepartmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedDepartmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedDepartmentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> enterpriseId = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> orderIndex = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedDepartmentsCompanion(
                id: id,
                name: name,
                enterpriseId: enterpriseId,
                parentId: parentId,
                orderIndex: orderIndex,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String enterpriseId,
                Value<String?> parentId = const Value.absent(),
                Value<int> orderIndex = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedDepartmentsCompanion.insert(
                id: id,
                name: name,
                enterpriseId: enterpriseId,
                parentId: parentId,
                orderIndex: orderIndex,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedDepartmentsTable, CachedDepartment>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedDepartmentsTable,
                    CachedDepartment
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedDepartmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedDepartmentsTable,
      CachedDepartment,
      $$CachedDepartmentsTableFilterComposer,
      $$CachedDepartmentsTableOrderingComposer,
      $$CachedDepartmentsTableAnnotationComposer,
      $$CachedDepartmentsTableCreateCompanionBuilder,
      $$CachedDepartmentsTableUpdateCompanionBuilder,
      (
        CachedDepartment,
        BaseReferences<
          _$AppDatabase,
          $CachedDepartmentsTable,
          CachedDepartment
        >,
      ),
      CachedDepartment,
      PrefetchHooks Function()
    >;
typedef $$CachedContractorsTableCreateCompanionBuilder =
    CachedContractorsCompanion Function({
      required String id,
      required String name,
      Value<String?> address,
      Value<bool> isActive,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedContractorsTableUpdateCompanionBuilder =
    CachedContractorsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> address,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedContractorsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedContractorsTable> {
  $$CachedContractorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedContractorsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedContractorsTable> {
  $$CachedContractorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedContractorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedContractorsTable> {
  $$CachedContractorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedContractorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedContractorsTable,
          CachedContractor,
          $$CachedContractorsTableFilterComposer,
          $$CachedContractorsTableOrderingComposer,
          $$CachedContractorsTableAnnotationComposer,
          $$CachedContractorsTableCreateCompanionBuilder,
          $$CachedContractorsTableUpdateCompanionBuilder,
          (
            CachedContractor,
            BaseReferences<
              _$AppDatabase,
              $CachedContractorsTable,
              CachedContractor
            >,
          ),
          CachedContractor,
          PrefetchHooks Function()
        > {
  $$CachedContractorsTableTableManager(
    _$AppDatabase db,
    $CachedContractorsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedContractorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedContractorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedContractorsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedContractorsCompanion(
                id: id,
                name: name,
                address: address,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> address = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedContractorsCompanion.insert(
                id: id,
                name: name,
                address: address,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedContractorsTable, CachedContractor>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedContractorsTable,
                    CachedContractor
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedContractorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedContractorsTable,
      CachedContractor,
      $$CachedContractorsTableFilterComposer,
      $$CachedContractorsTableOrderingComposer,
      $$CachedContractorsTableAnnotationComposer,
      $$CachedContractorsTableCreateCompanionBuilder,
      $$CachedContractorsTableUpdateCompanionBuilder,
      (
        CachedContractor,
        BaseReferences<
          _$AppDatabase,
          $CachedContractorsTable,
          CachedContractor
        >,
      ),
      CachedContractor,
      PrefetchHooks Function()
    >;
typedef $$CachedChecklistTypesTableCreateCompanionBuilder =
    CachedChecklistTypesCompanion Function({
      required String id,
      required String code,
      required String name,
      Value<String?> description,
      Value<bool> isActive,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedChecklistTypesTableUpdateCompanionBuilder =
    CachedChecklistTypesCompanion Function({
      Value<String> id,
      Value<String> code,
      Value<String> name,
      Value<String?> description,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedChecklistTypesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedChecklistTypesTable> {
  $$CachedChecklistTypesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedChecklistTypesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedChecklistTypesTable> {
  $$CachedChecklistTypesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedChecklistTypesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedChecklistTypesTable> {
  $$CachedChecklistTypesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedChecklistTypesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedChecklistTypesTable,
          CachedChecklistType,
          $$CachedChecklistTypesTableFilterComposer,
          $$CachedChecklistTypesTableOrderingComposer,
          $$CachedChecklistTypesTableAnnotationComposer,
          $$CachedChecklistTypesTableCreateCompanionBuilder,
          $$CachedChecklistTypesTableUpdateCompanionBuilder,
          (
            CachedChecklistType,
            BaseReferences<
              _$AppDatabase,
              $CachedChecklistTypesTable,
              CachedChecklistType
            >,
          ),
          CachedChecklistType,
          PrefetchHooks Function()
        > {
  $$CachedChecklistTypesTableTableManager(
    _$AppDatabase db,
    $CachedChecklistTypesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedChecklistTypesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedChecklistTypesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedChecklistTypesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedChecklistTypesCompanion(
                id: id,
                code: code,
                name: name,
                description: description,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required String name,
                Value<String?> description = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedChecklistTypesCompanion.insert(
                id: id,
                code: code,
                name: name,
                description: description,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedChecklistTypesTable, CachedChecklistType>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedChecklistTypesTable,
                    CachedChecklistType
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedChecklistTypesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedChecklistTypesTable,
      CachedChecklistType,
      $$CachedChecklistTypesTableFilterComposer,
      $$CachedChecklistTypesTableOrderingComposer,
      $$CachedChecklistTypesTableAnnotationComposer,
      $$CachedChecklistTypesTableCreateCompanionBuilder,
      $$CachedChecklistTypesTableUpdateCompanionBuilder,
      (
        CachedChecklistType,
        BaseReferences<
          _$AppDatabase,
          $CachedChecklistTypesTable,
          CachedChecklistType
        >,
      ),
      CachedChecklistType,
      PrefetchHooks Function()
    >;
typedef $$CachedInspectionsTableCreateCompanionBuilder =
    CachedInspectionsCompanion Function({
      required String id,
      Value<String> userId,
      Value<String?> inspectionNo,
      required String enterpriseId,
      Value<String?> departmentId,
      Value<String?> contractorOrganizationId,
      required String primaryInspectorId,
      required String status,
      Value<String> checklistTypesJson,
      Value<String> workPermitsJson,
      Value<String?> workplace,
      Value<String?> source,
      Value<int?> score,
      Value<int?> violationsCount,
      Value<DateTime?> startedAt,
      Value<DateTime?> completedAt,
      Value<DateTime?> createdAt,
      Value<String> syncState,
      Value<DateTime?> serverUpdatedAt,
      Value<bool> isDeleted,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedInspectionsTableUpdateCompanionBuilder =
    CachedInspectionsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String?> inspectionNo,
      Value<String> enterpriseId,
      Value<String?> departmentId,
      Value<String?> contractorOrganizationId,
      Value<String> primaryInspectorId,
      Value<String> status,
      Value<String> checklistTypesJson,
      Value<String> workPermitsJson,
      Value<String?> workplace,
      Value<String?> source,
      Value<int?> score,
      Value<int?> violationsCount,
      Value<DateTime?> startedAt,
      Value<DateTime?> completedAt,
      Value<DateTime?> createdAt,
      Value<String> syncState,
      Value<DateTime?> serverUpdatedAt,
      Value<bool> isDeleted,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedInspectionsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedInspectionsTable> {
  $$CachedInspectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inspectionNo => $composableBuilder(
    column: $table.inspectionNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get departmentId => $composableBuilder(
    column: $table.departmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contractorOrganizationId => $composableBuilder(
    column: $table.contractorOrganizationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryInspectorId => $composableBuilder(
    column: $table.primaryInspectorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checklistTypesJson => $composableBuilder(
    column: $table.checklistTypesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workPermitsJson => $composableBuilder(
    column: $table.workPermitsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workplace => $composableBuilder(
    column: $table.workplace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get violationsCount => $composableBuilder(
    column: $table.violationsCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedInspectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedInspectionsTable> {
  $$CachedInspectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inspectionNo => $composableBuilder(
    column: $table.inspectionNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get departmentId => $composableBuilder(
    column: $table.departmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contractorOrganizationId => $composableBuilder(
    column: $table.contractorOrganizationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryInspectorId => $composableBuilder(
    column: $table.primaryInspectorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checklistTypesJson => $composableBuilder(
    column: $table.checklistTypesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workPermitsJson => $composableBuilder(
    column: $table.workPermitsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workplace => $composableBuilder(
    column: $table.workplace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get violationsCount => $composableBuilder(
    column: $table.violationsCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedInspectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedInspectionsTable> {
  $$CachedInspectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get inspectionNo => $composableBuilder(
    column: $table.inspectionNo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get departmentId => $composableBuilder(
    column: $table.departmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contractorOrganizationId => $composableBuilder(
    column: $table.contractorOrganizationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get primaryInspectorId => $composableBuilder(
    column: $table.primaryInspectorId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get checklistTypesJson => $composableBuilder(
    column: $table.checklistTypesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get workPermitsJson => $composableBuilder(
    column: $table.workPermitsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get workplace =>
      $composableBuilder(column: $table.workplace, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<int> get violationsCount => $composableBuilder(
    column: $table.violationsCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedInspectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedInspectionsTable,
          CachedInspection,
          $$CachedInspectionsTableFilterComposer,
          $$CachedInspectionsTableOrderingComposer,
          $$CachedInspectionsTableAnnotationComposer,
          $$CachedInspectionsTableCreateCompanionBuilder,
          $$CachedInspectionsTableUpdateCompanionBuilder,
          (
            CachedInspection,
            BaseReferences<
              _$AppDatabase,
              $CachedInspectionsTable,
              CachedInspection
            >,
          ),
          CachedInspection,
          PrefetchHooks Function()
        > {
  $$CachedInspectionsTableTableManager(
    _$AppDatabase db,
    $CachedInspectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedInspectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedInspectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedInspectionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> inspectionNo = const Value.absent(),
                Value<String> enterpriseId = const Value.absent(),
                Value<String?> departmentId = const Value.absent(),
                Value<String?> contractorOrganizationId = const Value.absent(),
                Value<String> primaryInspectorId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> checklistTypesJson = const Value.absent(),
                Value<String> workPermitsJson = const Value.absent(),
                Value<String?> workplace = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<int?> score = const Value.absent(),
                Value<int?> violationsCount = const Value.absent(),
                Value<DateTime?> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedInspectionsCompanion(
                id: id,
                userId: userId,
                inspectionNo: inspectionNo,
                enterpriseId: enterpriseId,
                departmentId: departmentId,
                contractorOrganizationId: contractorOrganizationId,
                primaryInspectorId: primaryInspectorId,
                status: status,
                checklistTypesJson: checklistTypesJson,
                workPermitsJson: workPermitsJson,
                workplace: workplace,
                source: source,
                score: score,
                violationsCount: violationsCount,
                startedAt: startedAt,
                completedAt: completedAt,
                createdAt: createdAt,
                syncState: syncState,
                serverUpdatedAt: serverUpdatedAt,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                Value<String?> inspectionNo = const Value.absent(),
                required String enterpriseId,
                Value<String?> departmentId = const Value.absent(),
                Value<String?> contractorOrganizationId = const Value.absent(),
                required String primaryInspectorId,
                required String status,
                Value<String> checklistTypesJson = const Value.absent(),
                Value<String> workPermitsJson = const Value.absent(),
                Value<String?> workplace = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<int?> score = const Value.absent(),
                Value<int?> violationsCount = const Value.absent(),
                Value<DateTime?> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedInspectionsCompanion.insert(
                id: id,
                userId: userId,
                inspectionNo: inspectionNo,
                enterpriseId: enterpriseId,
                departmentId: departmentId,
                contractorOrganizationId: contractorOrganizationId,
                primaryInspectorId: primaryInspectorId,
                status: status,
                checklistTypesJson: checklistTypesJson,
                workPermitsJson: workPermitsJson,
                workplace: workplace,
                source: source,
                score: score,
                violationsCount: violationsCount,
                startedAt: startedAt,
                completedAt: completedAt,
                createdAt: createdAt,
                syncState: syncState,
                serverUpdatedAt: serverUpdatedAt,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedInspectionsTable, CachedInspection>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedInspectionsTable,
                    CachedInspection
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedInspectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedInspectionsTable,
      CachedInspection,
      $$CachedInspectionsTableFilterComposer,
      $$CachedInspectionsTableOrderingComposer,
      $$CachedInspectionsTableAnnotationComposer,
      $$CachedInspectionsTableCreateCompanionBuilder,
      $$CachedInspectionsTableUpdateCompanionBuilder,
      (
        CachedInspection,
        BaseReferences<
          _$AppDatabase,
          $CachedInspectionsTable,
          CachedInspection
        >,
      ),
      CachedInspection,
      PrefetchHooks Function()
    >;
typedef $$CachedChecklistsTableCreateCompanionBuilder =
    CachedChecklistsCompanion Function({
      required String id,
      Value<String> userId,
      required String inspectionId,
      Value<String?> templateId,
      required String checklistTypeCode,
      Value<String?> checklistName,
      Value<String?> status,
      Value<DateTime?> serverUpdatedAt,
      Value<bool> isDeleted,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedChecklistsTableUpdateCompanionBuilder =
    CachedChecklistsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> inspectionId,
      Value<String?> templateId,
      Value<String> checklistTypeCode,
      Value<String?> checklistName,
      Value<String?> status,
      Value<DateTime?> serverUpdatedAt,
      Value<bool> isDeleted,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedChecklistsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedChecklistsTable> {
  $$CachedChecklistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inspectionId => $composableBuilder(
    column: $table.inspectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checklistTypeCode => $composableBuilder(
    column: $table.checklistTypeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checklistName => $composableBuilder(
    column: $table.checklistName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedChecklistsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedChecklistsTable> {
  $$CachedChecklistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inspectionId => $composableBuilder(
    column: $table.inspectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checklistTypeCode => $composableBuilder(
    column: $table.checklistTypeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checklistName => $composableBuilder(
    column: $table.checklistName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedChecklistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedChecklistsTable> {
  $$CachedChecklistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get inspectionId => $composableBuilder(
    column: $table.inspectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checklistTypeCode => $composableBuilder(
    column: $table.checklistTypeCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checklistName => $composableBuilder(
    column: $table.checklistName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedChecklistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedChecklistsTable,
          CachedChecklist,
          $$CachedChecklistsTableFilterComposer,
          $$CachedChecklistsTableOrderingComposer,
          $$CachedChecklistsTableAnnotationComposer,
          $$CachedChecklistsTableCreateCompanionBuilder,
          $$CachedChecklistsTableUpdateCompanionBuilder,
          (
            CachedChecklist,
            BaseReferences<
              _$AppDatabase,
              $CachedChecklistsTable,
              CachedChecklist
            >,
          ),
          CachedChecklist,
          PrefetchHooks Function()
        > {
  $$CachedChecklistsTableTableManager(
    _$AppDatabase db,
    $CachedChecklistsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedChecklistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedChecklistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedChecklistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> inspectionId = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String> checklistTypeCode = const Value.absent(),
                Value<String?> checklistName = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedChecklistsCompanion(
                id: id,
                userId: userId,
                inspectionId: inspectionId,
                templateId: templateId,
                checklistTypeCode: checklistTypeCode,
                checklistName: checklistName,
                status: status,
                serverUpdatedAt: serverUpdatedAt,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String inspectionId,
                Value<String?> templateId = const Value.absent(),
                required String checklistTypeCode,
                Value<String?> checklistName = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedChecklistsCompanion.insert(
                id: id,
                userId: userId,
                inspectionId: inspectionId,
                templateId: templateId,
                checklistTypeCode: checklistTypeCode,
                checklistName: checklistName,
                status: status,
                serverUpdatedAt: serverUpdatedAt,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedChecklistsTable, CachedChecklist>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedChecklistsTable,
                    CachedChecklist
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedChecklistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedChecklistsTable,
      CachedChecklist,
      $$CachedChecklistsTableFilterComposer,
      $$CachedChecklistsTableOrderingComposer,
      $$CachedChecklistsTableAnnotationComposer,
      $$CachedChecklistsTableCreateCompanionBuilder,
      $$CachedChecklistsTableUpdateCompanionBuilder,
      (
        CachedChecklist,
        BaseReferences<_$AppDatabase, $CachedChecklistsTable, CachedChecklist>,
      ),
      CachedChecklist,
      PrefetchHooks Function()
    >;
typedef $$CachedQuestionsTableCreateCompanionBuilder =
    CachedQuestionsCompanion Function({
      required String checklistId,
      Value<String> userId,
      required String payloadJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CachedQuestionsTableUpdateCompanionBuilder =
    CachedQuestionsCompanion Function({
      Value<String> checklistId,
      Value<String> userId,
      Value<String> payloadJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedQuestionsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedQuestionsTable> {
  $$CachedQuestionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get checklistId => $composableBuilder(
    column: $table.checklistId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedQuestionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedQuestionsTable> {
  $$CachedQuestionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get checklistId => $composableBuilder(
    column: $table.checklistId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedQuestionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedQuestionsTable> {
  $$CachedQuestionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get checklistId => $composableBuilder(
    column: $table.checklistId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedQuestionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedQuestionsTable,
          CachedQuestion,
          $$CachedQuestionsTableFilterComposer,
          $$CachedQuestionsTableOrderingComposer,
          $$CachedQuestionsTableAnnotationComposer,
          $$CachedQuestionsTableCreateCompanionBuilder,
          $$CachedQuestionsTableUpdateCompanionBuilder,
          (
            CachedQuestion,
            BaseReferences<
              _$AppDatabase,
              $CachedQuestionsTable,
              CachedQuestion
            >,
          ),
          CachedQuestion,
          PrefetchHooks Function()
        > {
  $$CachedQuestionsTableTableManager(
    _$AppDatabase db,
    $CachedQuestionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedQuestionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedQuestionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedQuestionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> checklistId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedQuestionsCompanion(
                checklistId: checklistId,
                userId: userId,
                payloadJson: payloadJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String checklistId,
                Value<String> userId = const Value.absent(),
                required String payloadJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedQuestionsCompanion.insert(
                checklistId: checklistId,
                userId: userId,
                payloadJson: payloadJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedQuestionsTable, CachedQuestion>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedQuestionsTable,
                    CachedQuestion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedQuestionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedQuestionsTable,
      CachedQuestion,
      $$CachedQuestionsTableFilterComposer,
      $$CachedQuestionsTableOrderingComposer,
      $$CachedQuestionsTableAnnotationComposer,
      $$CachedQuestionsTableCreateCompanionBuilder,
      $$CachedQuestionsTableUpdateCompanionBuilder,
      (
        CachedQuestion,
        BaseReferences<_$AppDatabase, $CachedQuestionsTable, CachedQuestion>,
      ),
      CachedQuestion,
      PrefetchHooks Function()
    >;
typedef $$LocalAnswersTableCreateCompanionBuilder =
    LocalAnswersCompanion Function({
      required String localId,
      Value<String> userId,
      required String inspectionChecklistId,
      required String checklistItemId,
      required String status,
      Value<String?> naSubtype,
      Value<String?> comment,
      Value<DateTime?> answeredAt,
      Value<String?> serverAnswerId,
      Value<bool> isOffline,
      Value<DateTime?> syncedAt,
      Value<bool> dirty,
      Value<bool> isAuto,
      required DateTime updatedAt,
      Value<DateTime?> serverUpdatedAt,
      Value<int> rowid,
    });
typedef $$LocalAnswersTableUpdateCompanionBuilder =
    LocalAnswersCompanion Function({
      Value<String> localId,
      Value<String> userId,
      Value<String> inspectionChecklistId,
      Value<String> checklistItemId,
      Value<String> status,
      Value<String?> naSubtype,
      Value<String?> comment,
      Value<DateTime?> answeredAt,
      Value<String?> serverAnswerId,
      Value<bool> isOffline,
      Value<DateTime?> syncedAt,
      Value<bool> dirty,
      Value<bool> isAuto,
      Value<DateTime> updatedAt,
      Value<DateTime?> serverUpdatedAt,
      Value<int> rowid,
    });

class $$LocalAnswersTableFilterComposer
    extends Composer<_$AppDatabase, $LocalAnswersTable> {
  $$LocalAnswersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inspectionChecklistId => $composableBuilder(
    column: $table.inspectionChecklistId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checklistItemId => $composableBuilder(
    column: $table.checklistItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get naSubtype => $composableBuilder(
    column: $table.naSubtype,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverAnswerId => $composableBuilder(
    column: $table.serverAnswerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAuto => $composableBuilder(
    column: $table.isAuto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalAnswersTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAnswersTable> {
  $$LocalAnswersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inspectionChecklistId => $composableBuilder(
    column: $table.inspectionChecklistId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checklistItemId => $composableBuilder(
    column: $table.checklistItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get naSubtype => $composableBuilder(
    column: $table.naSubtype,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverAnswerId => $composableBuilder(
    column: $table.serverAnswerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOffline => $composableBuilder(
    column: $table.isOffline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAuto => $composableBuilder(
    column: $table.isAuto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalAnswersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAnswersTable> {
  $$LocalAnswersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get inspectionChecklistId => $composableBuilder(
    column: $table.inspectionChecklistId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checklistItemId => $composableBuilder(
    column: $table.checklistItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get naSubtype =>
      $composableBuilder(column: $table.naSubtype, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverAnswerId => $composableBuilder(
    column: $table.serverAnswerId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isOffline =>
      $composableBuilder(column: $table.isOffline, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<bool> get isAuto =>
      $composableBuilder(column: $table.isAuto, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );
}

class $$LocalAnswersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAnswersTable,
          LocalAnswer,
          $$LocalAnswersTableFilterComposer,
          $$LocalAnswersTableOrderingComposer,
          $$LocalAnswersTableAnnotationComposer,
          $$LocalAnswersTableCreateCompanionBuilder,
          $$LocalAnswersTableUpdateCompanionBuilder,
          (
            LocalAnswer,
            BaseReferences<_$AppDatabase, $LocalAnswersTable, LocalAnswer>,
          ),
          LocalAnswer,
          PrefetchHooks Function()
        > {
  $$LocalAnswersTableTableManager(_$AppDatabase db, $LocalAnswersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAnswersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAnswersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAnswersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> inspectionChecklistId = const Value.absent(),
                Value<String> checklistItemId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> naSubtype = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<String?> serverAnswerId = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<bool> isAuto = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAnswersCompanion(
                localId: localId,
                userId: userId,
                inspectionChecklistId: inspectionChecklistId,
                checklistItemId: checklistItemId,
                status: status,
                naSubtype: naSubtype,
                comment: comment,
                answeredAt: answeredAt,
                serverAnswerId: serverAnswerId,
                isOffline: isOffline,
                syncedAt: syncedAt,
                dirty: dirty,
                isAuto: isAuto,
                updatedAt: updatedAt,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String> userId = const Value.absent(),
                required String inspectionChecklistId,
                required String checklistItemId,
                required String status,
                Value<String?> naSubtype = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<String?> serverAnswerId = const Value.absent(),
                Value<bool> isOffline = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<bool> isAuto = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAnswersCompanion.insert(
                localId: localId,
                userId: userId,
                inspectionChecklistId: inspectionChecklistId,
                checklistItemId: checklistItemId,
                status: status,
                naSubtype: naSubtype,
                comment: comment,
                answeredAt: answeredAt,
                serverAnswerId: serverAnswerId,
                isOffline: isOffline,
                syncedAt: syncedAt,
                dirty: dirty,
                isAuto: isAuto,
                updatedAt: updatedAt,
                serverUpdatedAt: serverUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAnswersTable, LocalAnswer>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalAnswersTable,
                    LocalAnswer
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAnswersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAnswersTable,
      LocalAnswer,
      $$LocalAnswersTableFilterComposer,
      $$LocalAnswersTableOrderingComposer,
      $$LocalAnswersTableAnnotationComposer,
      $$LocalAnswersTableCreateCompanionBuilder,
      $$LocalAnswersTableUpdateCompanionBuilder,
      (
        LocalAnswer,
        BaseReferences<_$AppDatabase, $LocalAnswersTable, LocalAnswer>,
      ),
      LocalAnswer,
      PrefetchHooks Function()
    >;
typedef $$LocalPhotosTableCreateCompanionBuilder =
    LocalPhotosCompanion Function({
      required String localId,
      Value<String> userId,
      required String answerLocalId,
      required String localPath,
      Value<String?> mimeType,
      Value<int?> fileSize,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<bool> uploaded,
      Value<String?> serverPhotoId,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$LocalPhotosTableUpdateCompanionBuilder =
    LocalPhotosCompanion Function({
      Value<String> localId,
      Value<String> userId,
      Value<String> answerLocalId,
      Value<String> localPath,
      Value<String?> mimeType,
      Value<int?> fileSize,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<bool> uploaded,
      Value<String?> serverPhotoId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$LocalPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPhotosTable> {
  $$LocalPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerLocalId => $composableBuilder(
    column: $table.answerLocalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverPhotoId => $composableBuilder(
    column: $table.serverPhotoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPhotosTable> {
  $$LocalPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerLocalId => $composableBuilder(
    column: $table.answerLocalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverPhotoId => $composableBuilder(
    column: $table.serverPhotoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPhotosTable> {
  $$LocalPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get answerLocalId => $composableBuilder(
    column: $table.answerLocalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);

  GeneratedColumn<String> get serverPhotoId => $composableBuilder(
    column: $table.serverPhotoId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPhotosTable,
          LocalPhoto,
          $$LocalPhotosTableFilterComposer,
          $$LocalPhotosTableOrderingComposer,
          $$LocalPhotosTableAnnotationComposer,
          $$LocalPhotosTableCreateCompanionBuilder,
          $$LocalPhotosTableUpdateCompanionBuilder,
          (
            LocalPhoto,
            BaseReferences<_$AppDatabase, $LocalPhotosTable, LocalPhoto>,
          ),
          LocalPhoto,
          PrefetchHooks Function()
        > {
  $$LocalPhotosTableTableManager(_$AppDatabase db, $LocalPhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> answerLocalId = const Value.absent(),
                Value<String> localPath = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> fileSize = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<String?> serverPhotoId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPhotosCompanion(
                localId: localId,
                userId: userId,
                answerLocalId: answerLocalId,
                localPath: localPath,
                mimeType: mimeType,
                fileSize: fileSize,
                latitude: latitude,
                longitude: longitude,
                uploaded: uploaded,
                serverPhotoId: serverPhotoId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String> userId = const Value.absent(),
                required String answerLocalId,
                required String localPath,
                Value<String?> mimeType = const Value.absent(),
                Value<int?> fileSize = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<String?> serverPhotoId = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalPhotosCompanion.insert(
                localId: localId,
                userId: userId,
                answerLocalId: answerLocalId,
                localPath: localPath,
                mimeType: mimeType,
                fileSize: fileSize,
                latitude: latitude,
                longitude: longitude,
                uploaded: uploaded,
                serverPhotoId: serverPhotoId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPhotosTable, LocalPhoto>(table),
                  BaseReferences<_$AppDatabase, $LocalPhotosTable, LocalPhoto>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPhotosTable,
      LocalPhoto,
      $$LocalPhotosTableFilterComposer,
      $$LocalPhotosTableOrderingComposer,
      $$LocalPhotosTableAnnotationComposer,
      $$LocalPhotosTableCreateCompanionBuilder,
      $$LocalPhotosTableUpdateCompanionBuilder,
      (
        LocalPhoto,
        BaseReferences<_$AppDatabase, $LocalPhotosTable, LocalPhoto>,
      ),
      LocalPhoto,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplatesTableCreateCompanionBuilder =
    CachedTemplatesCompanion Function({
      required String id,
      Value<String> userId,
      required String name,
      required String typeCode,
      Value<int> version,
      Value<bool> isActive,
      Value<String?> enterpriseId,
      Value<DateTime?> serverUpdatedAt,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedTemplatesTableUpdateCompanionBuilder =
    CachedTemplatesCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> name,
      Value<String> typeCode,
      Value<int> version,
      Value<bool> isActive,
      Value<String?> enterpriseId,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedTemplatesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplatesTable> {
  $$CachedTemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get typeCode => $composableBuilder(
    column: $table.typeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplatesTable> {
  $$CachedTemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get typeCode => $composableBuilder(
    column: $table.typeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplatesTable> {
  $$CachedTemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get typeCode =>
      $composableBuilder(column: $table.typeCode, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get enterpriseId => $composableBuilder(
    column: $table.enterpriseId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedTemplatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplatesTable,
          CachedTemplate,
          $$CachedTemplatesTableFilterComposer,
          $$CachedTemplatesTableOrderingComposer,
          $$CachedTemplatesTableAnnotationComposer,
          $$CachedTemplatesTableCreateCompanionBuilder,
          $$CachedTemplatesTableUpdateCompanionBuilder,
          (
            CachedTemplate,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplatesTable,
              CachedTemplate
            >,
          ),
          CachedTemplate,
          PrefetchHooks Function()
        > {
  $$CachedTemplatesTableTableManager(
    _$AppDatabase db,
    $CachedTemplatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> typeCode = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String?> enterpriseId = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplatesCompanion(
                id: id,
                userId: userId,
                name: name,
                typeCode: typeCode,
                version: version,
                isActive: isActive,
                enterpriseId: enterpriseId,
                serverUpdatedAt: serverUpdatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String name,
                required String typeCode,
                Value<int> version = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String?> enterpriseId = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplatesCompanion.insert(
                id: id,
                userId: userId,
                name: name,
                typeCode: typeCode,
                version: version,
                isActive: isActive,
                enterpriseId: enterpriseId,
                serverUpdatedAt: serverUpdatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedTemplatesTable, CachedTemplate>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplatesTable,
                    CachedTemplate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplatesTable,
      CachedTemplate,
      $$CachedTemplatesTableFilterComposer,
      $$CachedTemplatesTableOrderingComposer,
      $$CachedTemplatesTableAnnotationComposer,
      $$CachedTemplatesTableCreateCompanionBuilder,
      $$CachedTemplatesTableUpdateCompanionBuilder,
      (
        CachedTemplate,
        BaseReferences<_$AppDatabase, $CachedTemplatesTable, CachedTemplate>,
      ),
      CachedTemplate,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplateSectionsTableCreateCompanionBuilder =
    CachedTemplateSectionsCompanion Function({
      required String id,
      Value<String> userId,
      required String templateId,
      required String name,
      Value<int> orderIndex,
      Value<String?> description,
      Value<int> rowid,
    });
typedef $$CachedTemplateSectionsTableUpdateCompanionBuilder =
    CachedTemplateSectionsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> templateId,
      Value<String> name,
      Value<int> orderIndex,
      Value<String?> description,
      Value<int> rowid,
    });

class $$CachedTemplateSectionsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplateSectionsTable> {
  $$CachedTemplateSectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplateSectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplateSectionsTable> {
  $$CachedTemplateSectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplateSectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplateSectionsTable> {
  $$CachedTemplateSectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );
}

class $$CachedTemplateSectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplateSectionsTable,
          CachedTemplateSection,
          $$CachedTemplateSectionsTableFilterComposer,
          $$CachedTemplateSectionsTableOrderingComposer,
          $$CachedTemplateSectionsTableAnnotationComposer,
          $$CachedTemplateSectionsTableCreateCompanionBuilder,
          $$CachedTemplateSectionsTableUpdateCompanionBuilder,
          (
            CachedTemplateSection,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplateSectionsTable,
              CachedTemplateSection
            >,
          ),
          CachedTemplateSection,
          PrefetchHooks Function()
        > {
  $$CachedTemplateSectionsTableTableManager(
    _$AppDatabase db,
    $CachedTemplateSectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplateSectionsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedTemplateSectionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedTemplateSectionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> orderIndex = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateSectionsCompanion(
                id: id,
                userId: userId,
                templateId: templateId,
                name: name,
                orderIndex: orderIndex,
                description: description,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String templateId,
                required String name,
                Value<int> orderIndex = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateSectionsCompanion.insert(
                id: id,
                userId: userId,
                templateId: templateId,
                name: name,
                orderIndex: orderIndex,
                description: description,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedTemplateSectionsTable,
                    CachedTemplateSection
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplateSectionsTable,
                    CachedTemplateSection
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplateSectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplateSectionsTable,
      CachedTemplateSection,
      $$CachedTemplateSectionsTableFilterComposer,
      $$CachedTemplateSectionsTableOrderingComposer,
      $$CachedTemplateSectionsTableAnnotationComposer,
      $$CachedTemplateSectionsTableCreateCompanionBuilder,
      $$CachedTemplateSectionsTableUpdateCompanionBuilder,
      (
        CachedTemplateSection,
        BaseReferences<
          _$AppDatabase,
          $CachedTemplateSectionsTable,
          CachedTemplateSection
        >,
      ),
      CachedTemplateSection,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplateItemsTableCreateCompanionBuilder =
    CachedTemplateItemsCompanion Function({
      required String id,
      Value<String> userId,
      required String templateId,
      required String sectionId,
      required String question,
      Value<int> orderIndex,
      Value<String?> category,
      Value<int> rowid,
    });
typedef $$CachedTemplateItemsTableUpdateCompanionBuilder =
    CachedTemplateItemsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> templateId,
      Value<String> sectionId,
      Value<String> question,
      Value<int> orderIndex,
      Value<String?> category,
      Value<int> rowid,
    });

class $$CachedTemplateItemsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemsTable> {
  $$CachedTemplateItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplateItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemsTable> {
  $$CachedTemplateItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplateItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemsTable> {
  $$CachedTemplateItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<int> get orderIndex => $composableBuilder(
    column: $table.orderIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);
}

class $$CachedTemplateItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplateItemsTable,
          CachedTemplateItem,
          $$CachedTemplateItemsTableFilterComposer,
          $$CachedTemplateItemsTableOrderingComposer,
          $$CachedTemplateItemsTableAnnotationComposer,
          $$CachedTemplateItemsTableCreateCompanionBuilder,
          $$CachedTemplateItemsTableUpdateCompanionBuilder,
          (
            CachedTemplateItem,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplateItemsTable,
              CachedTemplateItem
            >,
          ),
          CachedTemplateItem,
          PrefetchHooks Function()
        > {
  $$CachedTemplateItemsTableTableManager(
    _$AppDatabase db,
    $CachedTemplateItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplateItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedTemplateItemsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedTemplateItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> sectionId = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<int> orderIndex = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemsCompanion(
                id: id,
                userId: userId,
                templateId: templateId,
                sectionId: sectionId,
                question: question,
                orderIndex: orderIndex,
                category: category,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String templateId,
                required String sectionId,
                required String question,
                Value<int> orderIndex = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemsCompanion.insert(
                id: id,
                userId: userId,
                templateId: templateId,
                sectionId: sectionId,
                question: question,
                orderIndex: orderIndex,
                category: category,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedTemplateItemsTable, CachedTemplateItem>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplateItemsTable,
                    CachedTemplateItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplateItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplateItemsTable,
      CachedTemplateItem,
      $$CachedTemplateItemsTableFilterComposer,
      $$CachedTemplateItemsTableOrderingComposer,
      $$CachedTemplateItemsTableAnnotationComposer,
      $$CachedTemplateItemsTableCreateCompanionBuilder,
      $$CachedTemplateItemsTableUpdateCompanionBuilder,
      (
        CachedTemplateItem,
        BaseReferences<
          _$AppDatabase,
          $CachedTemplateItemsTable,
          CachedTemplateItem
        >,
      ),
      CachedTemplateItem,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplateItemFlagsTableCreateCompanionBuilder =
    CachedTemplateItemFlagsCompanion Function({
      required String itemId,
      Value<String> userId,
      Value<bool> stopWork,
      Value<bool> grossViolation,
      Value<String?> safetyRuleId,
      Value<bool> photoRequiredYes,
      Value<bool> photoRequiredNo,
      Value<bool> allowNa,
      Value<int> rowid,
    });
typedef $$CachedTemplateItemFlagsTableUpdateCompanionBuilder =
    CachedTemplateItemFlagsCompanion Function({
      Value<String> itemId,
      Value<String> userId,
      Value<bool> stopWork,
      Value<bool> grossViolation,
      Value<String?> safetyRuleId,
      Value<bool> photoRequiredYes,
      Value<bool> photoRequiredNo,
      Value<bool> allowNa,
      Value<int> rowid,
    });

class $$CachedTemplateItemFlagsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemFlagsTable> {
  $$CachedTemplateItemFlagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get stopWork => $composableBuilder(
    column: $table.stopWork,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get grossViolation => $composableBuilder(
    column: $table.grossViolation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get safetyRuleId => $composableBuilder(
    column: $table.safetyRuleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get photoRequiredYes => $composableBuilder(
    column: $table.photoRequiredYes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get photoRequiredNo => $composableBuilder(
    column: $table.photoRequiredNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowNa => $composableBuilder(
    column: $table.allowNa,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplateItemFlagsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemFlagsTable> {
  $$CachedTemplateItemFlagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get stopWork => $composableBuilder(
    column: $table.stopWork,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get grossViolation => $composableBuilder(
    column: $table.grossViolation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get safetyRuleId => $composableBuilder(
    column: $table.safetyRuleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get photoRequiredYes => $composableBuilder(
    column: $table.photoRequiredYes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get photoRequiredNo => $composableBuilder(
    column: $table.photoRequiredNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowNa => $composableBuilder(
    column: $table.allowNa,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplateItemFlagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemFlagsTable> {
  $$CachedTemplateItemFlagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<bool> get stopWork =>
      $composableBuilder(column: $table.stopWork, builder: (column) => column);

  GeneratedColumn<bool> get grossViolation => $composableBuilder(
    column: $table.grossViolation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get safetyRuleId => $composableBuilder(
    column: $table.safetyRuleId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get photoRequiredYes => $composableBuilder(
    column: $table.photoRequiredYes,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get photoRequiredNo => $composableBuilder(
    column: $table.photoRequiredNo,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowNa =>
      $composableBuilder(column: $table.allowNa, builder: (column) => column);
}

class $$CachedTemplateItemFlagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplateItemFlagsTable,
          CachedTemplateItemFlag,
          $$CachedTemplateItemFlagsTableFilterComposer,
          $$CachedTemplateItemFlagsTableOrderingComposer,
          $$CachedTemplateItemFlagsTableAnnotationComposer,
          $$CachedTemplateItemFlagsTableCreateCompanionBuilder,
          $$CachedTemplateItemFlagsTableUpdateCompanionBuilder,
          (
            CachedTemplateItemFlag,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplateItemFlagsTable,
              CachedTemplateItemFlag
            >,
          ),
          CachedTemplateItemFlag,
          PrefetchHooks Function()
        > {
  $$CachedTemplateItemFlagsTableTableManager(
    _$AppDatabase db,
    $CachedTemplateItemFlagsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplateItemFlagsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedTemplateItemFlagsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedTemplateItemFlagsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<bool> stopWork = const Value.absent(),
                Value<bool> grossViolation = const Value.absent(),
                Value<String?> safetyRuleId = const Value.absent(),
                Value<bool> photoRequiredYes = const Value.absent(),
                Value<bool> photoRequiredNo = const Value.absent(),
                Value<bool> allowNa = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemFlagsCompanion(
                itemId: itemId,
                userId: userId,
                stopWork: stopWork,
                grossViolation: grossViolation,
                safetyRuleId: safetyRuleId,
                photoRequiredYes: photoRequiredYes,
                photoRequiredNo: photoRequiredNo,
                allowNa: allowNa,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                Value<String> userId = const Value.absent(),
                Value<bool> stopWork = const Value.absent(),
                Value<bool> grossViolation = const Value.absent(),
                Value<String?> safetyRuleId = const Value.absent(),
                Value<bool> photoRequiredYes = const Value.absent(),
                Value<bool> photoRequiredNo = const Value.absent(),
                Value<bool> allowNa = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemFlagsCompanion.insert(
                itemId: itemId,
                userId: userId,
                stopWork: stopWork,
                grossViolation: grossViolation,
                safetyRuleId: safetyRuleId,
                photoRequiredYes: photoRequiredYes,
                photoRequiredNo: photoRequiredNo,
                allowNa: allowNa,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedTemplateItemFlagsTable,
                    CachedTemplateItemFlag
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplateItemFlagsTable,
                    CachedTemplateItemFlag
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplateItemFlagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplateItemFlagsTable,
      CachedTemplateItemFlag,
      $$CachedTemplateItemFlagsTableFilterComposer,
      $$CachedTemplateItemFlagsTableOrderingComposer,
      $$CachedTemplateItemFlagsTableAnnotationComposer,
      $$CachedTemplateItemFlagsTableCreateCompanionBuilder,
      $$CachedTemplateItemFlagsTableUpdateCompanionBuilder,
      (
        CachedTemplateItemFlag,
        BaseReferences<
          _$AppDatabase,
          $CachedTemplateItemFlagsTable,
          CachedTemplateItemFlag
        >,
      ),
      CachedTemplateItemFlag,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplateItemRefsTableCreateCompanionBuilder =
    CachedTemplateItemRefsCompanion Function({
      required String id,
      Value<String> userId,
      required String itemId,
      Value<String?> normativeDoc,
      Value<String?> normativeClause,
      Value<String?> normativeText,
      Value<int> rowid,
    });
typedef $$CachedTemplateItemRefsTableUpdateCompanionBuilder =
    CachedTemplateItemRefsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> itemId,
      Value<String?> normativeDoc,
      Value<String?> normativeClause,
      Value<String?> normativeText,
      Value<int> rowid,
    });

class $$CachedTemplateItemRefsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemRefsTable> {
  $$CachedTemplateItemRefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normativeDoc => $composableBuilder(
    column: $table.normativeDoc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normativeClause => $composableBuilder(
    column: $table.normativeClause,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normativeText => $composableBuilder(
    column: $table.normativeText,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplateItemRefsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemRefsTable> {
  $$CachedTemplateItemRefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normativeDoc => $composableBuilder(
    column: $table.normativeDoc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normativeClause => $composableBuilder(
    column: $table.normativeClause,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normativeText => $composableBuilder(
    column: $table.normativeText,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplateItemRefsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemRefsTable> {
  $$CachedTemplateItemRefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get normativeDoc => $composableBuilder(
    column: $table.normativeDoc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get normativeClause => $composableBuilder(
    column: $table.normativeClause,
    builder: (column) => column,
  );

  GeneratedColumn<String> get normativeText => $composableBuilder(
    column: $table.normativeText,
    builder: (column) => column,
  );
}

class $$CachedTemplateItemRefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplateItemRefsTable,
          CachedTemplateItemRef,
          $$CachedTemplateItemRefsTableFilterComposer,
          $$CachedTemplateItemRefsTableOrderingComposer,
          $$CachedTemplateItemRefsTableAnnotationComposer,
          $$CachedTemplateItemRefsTableCreateCompanionBuilder,
          $$CachedTemplateItemRefsTableUpdateCompanionBuilder,
          (
            CachedTemplateItemRef,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplateItemRefsTable,
              CachedTemplateItemRef
            >,
          ),
          CachedTemplateItemRef,
          PrefetchHooks Function()
        > {
  $$CachedTemplateItemRefsTableTableManager(
    _$AppDatabase db,
    $CachedTemplateItemRefsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplateItemRefsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedTemplateItemRefsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedTemplateItemRefsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String?> normativeDoc = const Value.absent(),
                Value<String?> normativeClause = const Value.absent(),
                Value<String?> normativeText = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemRefsCompanion(
                id: id,
                userId: userId,
                itemId: itemId,
                normativeDoc: normativeDoc,
                normativeClause: normativeClause,
                normativeText: normativeText,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String itemId,
                Value<String?> normativeDoc = const Value.absent(),
                Value<String?> normativeClause = const Value.absent(),
                Value<String?> normativeText = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemRefsCompanion.insert(
                id: id,
                userId: userId,
                itemId: itemId,
                normativeDoc: normativeDoc,
                normativeClause: normativeClause,
                normativeText: normativeText,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedTemplateItemRefsTable,
                    CachedTemplateItemRef
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplateItemRefsTable,
                    CachedTemplateItemRef
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplateItemRefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplateItemRefsTable,
      CachedTemplateItemRef,
      $$CachedTemplateItemRefsTableFilterComposer,
      $$CachedTemplateItemRefsTableOrderingComposer,
      $$CachedTemplateItemRefsTableAnnotationComposer,
      $$CachedTemplateItemRefsTableCreateCompanionBuilder,
      $$CachedTemplateItemRefsTableUpdateCompanionBuilder,
      (
        CachedTemplateItemRef,
        BaseReferences<
          _$AppDatabase,
          $CachedTemplateItemRefsTable,
          CachedTemplateItemRef
        >,
      ),
      CachedTemplateItemRef,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplateItemEstimatesTableCreateCompanionBuilder =
    CachedTemplateItemEstimatesCompanion Function({
      required String itemId,
      Value<String> userId,
      Value<int> estimatedSeconds,
      Value<double> weight,
      Value<int> rowid,
    });
typedef $$CachedTemplateItemEstimatesTableUpdateCompanionBuilder =
    CachedTemplateItemEstimatesCompanion Function({
      Value<String> itemId,
      Value<String> userId,
      Value<int> estimatedSeconds,
      Value<double> weight,
      Value<int> rowid,
    });

class $$CachedTemplateItemEstimatesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemEstimatesTable> {
  $$CachedTemplateItemEstimatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedSeconds => $composableBuilder(
    column: $table.estimatedSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get weight => $composableBuilder(
    column: $table.weight,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplateItemEstimatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemEstimatesTable> {
  $$CachedTemplateItemEstimatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedSeconds => $composableBuilder(
    column: $table.estimatedSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get weight => $composableBuilder(
    column: $table.weight,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplateItemEstimatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplateItemEstimatesTable> {
  $$CachedTemplateItemEstimatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get estimatedSeconds => $composableBuilder(
    column: $table.estimatedSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<double> get weight =>
      $composableBuilder(column: $table.weight, builder: (column) => column);
}

class $$CachedTemplateItemEstimatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplateItemEstimatesTable,
          CachedTemplateItemEstimate,
          $$CachedTemplateItemEstimatesTableFilterComposer,
          $$CachedTemplateItemEstimatesTableOrderingComposer,
          $$CachedTemplateItemEstimatesTableAnnotationComposer,
          $$CachedTemplateItemEstimatesTableCreateCompanionBuilder,
          $$CachedTemplateItemEstimatesTableUpdateCompanionBuilder,
          (
            CachedTemplateItemEstimate,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplateItemEstimatesTable,
              CachedTemplateItemEstimate
            >,
          ),
          CachedTemplateItemEstimate,
          PrefetchHooks Function()
        > {
  $$CachedTemplateItemEstimatesTableTableManager(
    _$AppDatabase db,
    $CachedTemplateItemEstimatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplateItemEstimatesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedTemplateItemEstimatesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedTemplateItemEstimatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> itemId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> estimatedSeconds = const Value.absent(),
                Value<double> weight = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemEstimatesCompanion(
                itemId: itemId,
                userId: userId,
                estimatedSeconds: estimatedSeconds,
                weight: weight,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemId,
                Value<String> userId = const Value.absent(),
                Value<int> estimatedSeconds = const Value.absent(),
                Value<double> weight = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateItemEstimatesCompanion.insert(
                itemId: itemId,
                userId: userId,
                estimatedSeconds: estimatedSeconds,
                weight: weight,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedTemplateItemEstimatesTable,
                    CachedTemplateItemEstimate
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplateItemEstimatesTable,
                    CachedTemplateItemEstimate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplateItemEstimatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplateItemEstimatesTable,
      CachedTemplateItemEstimate,
      $$CachedTemplateItemEstimatesTableFilterComposer,
      $$CachedTemplateItemEstimatesTableOrderingComposer,
      $$CachedTemplateItemEstimatesTableAnnotationComposer,
      $$CachedTemplateItemEstimatesTableCreateCompanionBuilder,
      $$CachedTemplateItemEstimatesTableUpdateCompanionBuilder,
      (
        CachedTemplateItemEstimate,
        BaseReferences<
          _$AppDatabase,
          $CachedTemplateItemEstimatesTable,
          CachedTemplateItemEstimate
        >,
      ),
      CachedTemplateItemEstimate,
      PrefetchHooks Function()
    >;
typedef $$CachedTemplateDependenciesTableCreateCompanionBuilder =
    CachedTemplateDependenciesCompanion Function({
      required String id,
      Value<String> userId,
      required String templateId,
      required String triggerItemId,
      required String dependentItemId,
      Value<String> triggerStatus,
      required String autoStatus,
      Value<String?> autoNaSubtype,
      Value<int> rowid,
    });
typedef $$CachedTemplateDependenciesTableUpdateCompanionBuilder =
    CachedTemplateDependenciesCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String> templateId,
      Value<String> triggerItemId,
      Value<String> dependentItemId,
      Value<String> triggerStatus,
      Value<String> autoStatus,
      Value<String?> autoNaSubtype,
      Value<int> rowid,
    });

class $$CachedTemplateDependenciesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTemplateDependenciesTable> {
  $$CachedTemplateDependenciesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triggerItemId => $composableBuilder(
    column: $table.triggerItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dependentItemId => $composableBuilder(
    column: $table.dependentItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triggerStatus => $composableBuilder(
    column: $table.triggerStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get autoStatus => $composableBuilder(
    column: $table.autoStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get autoNaSubtype => $composableBuilder(
    column: $table.autoNaSubtype,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTemplateDependenciesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTemplateDependenciesTable> {
  $$CachedTemplateDependenciesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triggerItemId => $composableBuilder(
    column: $table.triggerItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dependentItemId => $composableBuilder(
    column: $table.dependentItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triggerStatus => $composableBuilder(
    column: $table.triggerStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get autoStatus => $composableBuilder(
    column: $table.autoStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get autoNaSubtype => $composableBuilder(
    column: $table.autoNaSubtype,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTemplateDependenciesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTemplateDependenciesTable> {
  $$CachedTemplateDependenciesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get triggerItemId => $composableBuilder(
    column: $table.triggerItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dependentItemId => $composableBuilder(
    column: $table.dependentItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get triggerStatus => $composableBuilder(
    column: $table.triggerStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get autoStatus => $composableBuilder(
    column: $table.autoStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get autoNaSubtype => $composableBuilder(
    column: $table.autoNaSubtype,
    builder: (column) => column,
  );
}

class $$CachedTemplateDependenciesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTemplateDependenciesTable,
          CachedTemplateDependency,
          $$CachedTemplateDependenciesTableFilterComposer,
          $$CachedTemplateDependenciesTableOrderingComposer,
          $$CachedTemplateDependenciesTableAnnotationComposer,
          $$CachedTemplateDependenciesTableCreateCompanionBuilder,
          $$CachedTemplateDependenciesTableUpdateCompanionBuilder,
          (
            CachedTemplateDependency,
            BaseReferences<
              _$AppDatabase,
              $CachedTemplateDependenciesTable,
              CachedTemplateDependency
            >,
          ),
          CachedTemplateDependency,
          PrefetchHooks Function()
        > {
  $$CachedTemplateDependenciesTableTableManager(
    _$AppDatabase db,
    $CachedTemplateDependenciesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTemplateDependenciesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedTemplateDependenciesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedTemplateDependenciesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> triggerItemId = const Value.absent(),
                Value<String> dependentItemId = const Value.absent(),
                Value<String> triggerStatus = const Value.absent(),
                Value<String> autoStatus = const Value.absent(),
                Value<String?> autoNaSubtype = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateDependenciesCompanion(
                id: id,
                userId: userId,
                templateId: templateId,
                triggerItemId: triggerItemId,
                dependentItemId: dependentItemId,
                triggerStatus: triggerStatus,
                autoStatus: autoStatus,
                autoNaSubtype: autoNaSubtype,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String templateId,
                required String triggerItemId,
                required String dependentItemId,
                Value<String> triggerStatus = const Value.absent(),
                required String autoStatus,
                Value<String?> autoNaSubtype = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTemplateDependenciesCompanion.insert(
                id: id,
                userId: userId,
                templateId: templateId,
                triggerItemId: triggerItemId,
                dependentItemId: dependentItemId,
                triggerStatus: triggerStatus,
                autoStatus: autoStatus,
                autoNaSubtype: autoNaSubtype,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedTemplateDependenciesTable,
                    CachedTemplateDependency
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTemplateDependenciesTable,
                    CachedTemplateDependency
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTemplateDependenciesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTemplateDependenciesTable,
      CachedTemplateDependency,
      $$CachedTemplateDependenciesTableFilterComposer,
      $$CachedTemplateDependenciesTableOrderingComposer,
      $$CachedTemplateDependenciesTableAnnotationComposer,
      $$CachedTemplateDependenciesTableCreateCompanionBuilder,
      $$CachedTemplateDependenciesTableUpdateCompanionBuilder,
      (
        CachedTemplateDependency,
        BaseReferences<
          _$AppDatabase,
          $CachedTemplateDependenciesTable,
          CachedTemplateDependency
        >,
      ),
      CachedTemplateDependency,
      PrefetchHooks Function()
    >;
typedef $$CachedPhotosTableCreateCompanionBuilder =
    CachedPhotosCompanion Function({
      required String serverPhotoId,
      Value<String> userId,
      required String answerId,
      Value<String?> answerLocalId,
      Value<String?> localPath,
      Value<String?> thumbnailPath,
      Value<int?> fileSize,
      Value<String?> mimeType,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> checksum,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime?> downloadedAt,
      Value<bool> isDeleted,
      Value<int> rowid,
    });
typedef $$CachedPhotosTableUpdateCompanionBuilder =
    CachedPhotosCompanion Function({
      Value<String> serverPhotoId,
      Value<String> userId,
      Value<String> answerId,
      Value<String?> answerLocalId,
      Value<String?> localPath,
      Value<String?> thumbnailPath,
      Value<int?> fileSize,
      Value<String?> mimeType,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> checksum,
      Value<DateTime?> serverUpdatedAt,
      Value<DateTime?> downloadedAt,
      Value<bool> isDeleted,
      Value<int> rowid,
    });

class $$CachedPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPhotosTable> {
  $$CachedPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get serverPhotoId => $composableBuilder(
    column: $table.serverPhotoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerId => $composableBuilder(
    column: $table.answerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerLocalId => $composableBuilder(
    column: $table.answerLocalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPhotosTable> {
  $$CachedPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get serverPhotoId => $composableBuilder(
    column: $table.serverPhotoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerId => $composableBuilder(
    column: $table.answerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerLocalId => $composableBuilder(
    column: $table.answerLocalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPhotosTable> {
  $$CachedPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get serverPhotoId => $composableBuilder(
    column: $table.serverPhotoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get answerId =>
      $composableBuilder(column: $table.answerId, builder: (column) => column);

  GeneratedColumn<String> get answerLocalId => $composableBuilder(
    column: $table.answerLocalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<DateTime> get serverUpdatedAt => $composableBuilder(
    column: $table.serverUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);
}

class $$CachedPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPhotosTable,
          CachedPhoto,
          $$CachedPhotosTableFilterComposer,
          $$CachedPhotosTableOrderingComposer,
          $$CachedPhotosTableAnnotationComposer,
          $$CachedPhotosTableCreateCompanionBuilder,
          $$CachedPhotosTableUpdateCompanionBuilder,
          (
            CachedPhoto,
            BaseReferences<_$AppDatabase, $CachedPhotosTable, CachedPhoto>,
          ),
          CachedPhoto,
          PrefetchHooks Function()
        > {
  $$CachedPhotosTableTableManager(_$AppDatabase db, $CachedPhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> serverPhotoId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> answerId = const Value.absent(),
                Value<String?> answerLocalId = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<int?> fileSize = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> downloadedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPhotosCompanion(
                serverPhotoId: serverPhotoId,
                userId: userId,
                answerId: answerId,
                answerLocalId: answerLocalId,
                localPath: localPath,
                thumbnailPath: thumbnailPath,
                fileSize: fileSize,
                mimeType: mimeType,
                latitude: latitude,
                longitude: longitude,
                checksum: checksum,
                serverUpdatedAt: serverUpdatedAt,
                downloadedAt: downloadedAt,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String serverPhotoId,
                Value<String> userId = const Value.absent(),
                required String answerId,
                Value<String?> answerLocalId = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<int?> fileSize = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<DateTime?> serverUpdatedAt = const Value.absent(),
                Value<DateTime?> downloadedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPhotosCompanion.insert(
                serverPhotoId: serverPhotoId,
                userId: userId,
                answerId: answerId,
                answerLocalId: answerLocalId,
                localPath: localPath,
                thumbnailPath: thumbnailPath,
                fileSize: fileSize,
                mimeType: mimeType,
                latitude: latitude,
                longitude: longitude,
                checksum: checksum,
                serverUpdatedAt: serverUpdatedAt,
                downloadedAt: downloadedAt,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedPhotosTable, CachedPhoto>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPhotosTable,
                    CachedPhoto
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPhotosTable,
      CachedPhoto,
      $$CachedPhotosTableFilterComposer,
      $$CachedPhotosTableOrderingComposer,
      $$CachedPhotosTableAnnotationComposer,
      $$CachedPhotosTableCreateCompanionBuilder,
      $$CachedPhotosTableUpdateCompanionBuilder,
      (
        CachedPhoto,
        BaseReferences<_$AppDatabase, $CachedPhotosTable, CachedPhoto>,
      ),
      CachedPhoto,
      PrefetchHooks Function()
    >;
typedef $$LocalIdMapTableCreateCompanionBuilder =
    LocalIdMapCompanion Function({
      required String localId,
      Value<String> userId,
      required String entityType,
      required String serverId,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalIdMapTableUpdateCompanionBuilder =
    LocalIdMapCompanion Function({
      Value<String> localId,
      Value<String> userId,
      Value<String> entityType,
      Value<String> serverId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalIdMapTableFilterComposer
    extends Composer<_$AppDatabase, $LocalIdMapTable> {
  $$LocalIdMapTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalIdMapTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalIdMapTable> {
  $$LocalIdMapTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalIdMapTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalIdMapTable> {
  $$LocalIdMapTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalIdMapTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalIdMapTable,
          LocalIdMapData,
          $$LocalIdMapTableFilterComposer,
          $$LocalIdMapTableOrderingComposer,
          $$LocalIdMapTableAnnotationComposer,
          $$LocalIdMapTableCreateCompanionBuilder,
          $$LocalIdMapTableUpdateCompanionBuilder,
          (
            LocalIdMapData,
            BaseReferences<_$AppDatabase, $LocalIdMapTable, LocalIdMapData>,
          ),
          LocalIdMapData,
          PrefetchHooks Function()
        > {
  $$LocalIdMapTableTableManager(_$AppDatabase db, $LocalIdMapTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalIdMapTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalIdMapTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalIdMapTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> serverId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalIdMapCompanion(
                localId: localId,
                userId: userId,
                entityType: entityType,
                serverId: serverId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String> userId = const Value.absent(),
                required String entityType,
                required String serverId,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalIdMapCompanion.insert(
                localId: localId,
                userId: userId,
                entityType: entityType,
                serverId: serverId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalIdMapTable, LocalIdMapData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalIdMapTable,
                    LocalIdMapData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalIdMapTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalIdMapTable,
      LocalIdMapData,
      $$LocalIdMapTableFilterComposer,
      $$LocalIdMapTableOrderingComposer,
      $$LocalIdMapTableAnnotationComposer,
      $$LocalIdMapTableCreateCompanionBuilder,
      $$LocalIdMapTableUpdateCompanionBuilder,
      (
        LocalIdMapData,
        BaseReferences<_$AppDatabase, $LocalIdMapTable, LocalIdMapData>,
      ),
      LocalIdMapData,
      PrefetchHooks Function()
    >;
typedef $$SyncMetaTableCreateCompanionBuilder =
    SyncMetaCompanion Function({
      required String userId,
      Value<DateTime?> lastSyncAt,
      Value<String?> lastServerVersion,
      Value<String?> serverTime,
      Value<DateTime?> bootstrapCompletedAt,
      Value<int> rowid,
    });
typedef $$SyncMetaTableUpdateCompanionBuilder =
    SyncMetaCompanion Function({
      Value<String> userId,
      Value<DateTime?> lastSyncAt,
      Value<String?> lastServerVersion,
      Value<String?> serverTime,
      Value<DateTime?> bootstrapCompletedAt,
      Value<int> rowid,
    });

class $$SyncMetaTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetaTable> {
  $$SyncMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastServerVersion => $composableBuilder(
    column: $table.lastServerVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverTime => $composableBuilder(
    column: $table.serverTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get bootstrapCompletedAt => $composableBuilder(
    column: $table.bootstrapCompletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetaTable> {
  $$SyncMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastServerVersion => $composableBuilder(
    column: $table.lastServerVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverTime => $composableBuilder(
    column: $table.serverTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get bootstrapCompletedAt => $composableBuilder(
    column: $table.bootstrapCompletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetaTable> {
  $$SyncMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastServerVersion => $composableBuilder(
    column: $table.lastServerVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverTime => $composableBuilder(
    column: $table.serverTime,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get bootstrapCompletedAt => $composableBuilder(
    column: $table.bootstrapCompletedAt,
    builder: (column) => column,
  );
}

class $$SyncMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncMetaTable,
          SyncMetaData,
          $$SyncMetaTableFilterComposer,
          $$SyncMetaTableOrderingComposer,
          $$SyncMetaTableAnnotationComposer,
          $$SyncMetaTableCreateCompanionBuilder,
          $$SyncMetaTableUpdateCompanionBuilder,
          (
            SyncMetaData,
            BaseReferences<_$AppDatabase, $SyncMetaTable, SyncMetaData>,
          ),
          SyncMetaData,
          PrefetchHooks Function()
        > {
  $$SyncMetaTableTableManager(_$AppDatabase db, $SyncMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<String?> lastServerVersion = const Value.absent(),
                Value<String?> serverTime = const Value.absent(),
                Value<DateTime?> bootstrapCompletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetaCompanion(
                userId: userId,
                lastSyncAt: lastSyncAt,
                lastServerVersion: lastServerVersion,
                serverTime: serverTime,
                bootstrapCompletedAt: bootstrapCompletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<String?> lastServerVersion = const Value.absent(),
                Value<String?> serverTime = const Value.absent(),
                Value<DateTime?> bootstrapCompletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetaCompanion.insert(
                userId: userId,
                lastSyncAt: lastSyncAt,
                lastServerVersion: lastServerVersion,
                serverTime: serverTime,
                bootstrapCompletedAt: bootstrapCompletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncMetaTable, SyncMetaData>(table),
                  BaseReferences<_$AppDatabase, $SyncMetaTable, SyncMetaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncMetaTable,
      SyncMetaData,
      $$SyncMetaTableFilterComposer,
      $$SyncMetaTableOrderingComposer,
      $$SyncMetaTableAnnotationComposer,
      $$SyncMetaTableCreateCompanionBuilder,
      $$SyncMetaTableUpdateCompanionBuilder,
      (
        SyncMetaData,
        BaseReferences<_$AppDatabase, $SyncMetaTable, SyncMetaData>,
      ),
      SyncMetaData,
      PrefetchHooks Function()
    >;
typedef $$SyncQueueTableCreateCompanionBuilder =
    SyncQueueCompanion Function({
      Value<int> id,
      Value<String> userId,
      required String entityType,
      required String entityId,
      required String operation,
      Value<String> payloadJson,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime?> nextAttemptAt,
      Value<String?> lastError,
      required DateTime createdAt,
    });
typedef $$SyncQueueTableUpdateCompanionBuilder =
    SyncQueueCompanion Function({
      Value<int> id,
      Value<String> userId,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> operation,
      Value<String> payloadJson,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime?> nextAttemptAt,
      Value<String?> lastError,
      Value<DateTime> createdAt,
    });

class $$SyncQueueTableFilterComposer
    extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncQueueTable,
          SyncQueueData,
          $$SyncQueueTableFilterComposer,
          $$SyncQueueTableOrderingComposer,
          $$SyncQueueTableAnnotationComposer,
          $$SyncQueueTableCreateCompanionBuilder,
          $$SyncQueueTableUpdateCompanionBuilder,
          (
            SyncQueueData,
            BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueData>,
          ),
          SyncQueueData,
          PrefetchHooks Function()
        > {
  $$SyncQueueTableTableManager(_$AppDatabase db, $SyncQueueTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncQueueCompanion(
                id: id,
                userId: userId,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                payloadJson: payloadJson,
                status: status,
                retryCount: retryCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                required String entityType,
                required String entityId,
                required String operation,
                Value<String> payloadJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required DateTime createdAt,
              }) => SyncQueueCompanion.insert(
                id: id,
                userId: userId,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                payloadJson: payloadJson,
                status: status,
                retryCount: retryCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncQueueTable, SyncQueueData>(table),
                  BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncQueueTable,
      SyncQueueData,
      $$SyncQueueTableFilterComposer,
      $$SyncQueueTableOrderingComposer,
      $$SyncQueueTableAnnotationComposer,
      $$SyncQueueTableCreateCompanionBuilder,
      $$SyncQueueTableUpdateCompanionBuilder,
      (
        SyncQueueData,
        BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueData>,
      ),
      SyncQueueData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedOrganizationsTableTableManager get cachedOrganizations =>
      $$CachedOrganizationsTableTableManager(_db, _db.cachedOrganizations);
  $$CachedEnterprisesTableTableManager get cachedEnterprises =>
      $$CachedEnterprisesTableTableManager(_db, _db.cachedEnterprises);
  $$CachedDepartmentsTableTableManager get cachedDepartments =>
      $$CachedDepartmentsTableTableManager(_db, _db.cachedDepartments);
  $$CachedContractorsTableTableManager get cachedContractors =>
      $$CachedContractorsTableTableManager(_db, _db.cachedContractors);
  $$CachedChecklistTypesTableTableManager get cachedChecklistTypes =>
      $$CachedChecklistTypesTableTableManager(_db, _db.cachedChecklistTypes);
  $$CachedInspectionsTableTableManager get cachedInspections =>
      $$CachedInspectionsTableTableManager(_db, _db.cachedInspections);
  $$CachedChecklistsTableTableManager get cachedChecklists =>
      $$CachedChecklistsTableTableManager(_db, _db.cachedChecklists);
  $$CachedQuestionsTableTableManager get cachedQuestions =>
      $$CachedQuestionsTableTableManager(_db, _db.cachedQuestions);
  $$LocalAnswersTableTableManager get localAnswers =>
      $$LocalAnswersTableTableManager(_db, _db.localAnswers);
  $$LocalPhotosTableTableManager get localPhotos =>
      $$LocalPhotosTableTableManager(_db, _db.localPhotos);
  $$CachedTemplatesTableTableManager get cachedTemplates =>
      $$CachedTemplatesTableTableManager(_db, _db.cachedTemplates);
  $$CachedTemplateSectionsTableTableManager get cachedTemplateSections =>
      $$CachedTemplateSectionsTableTableManager(
        _db,
        _db.cachedTemplateSections,
      );
  $$CachedTemplateItemsTableTableManager get cachedTemplateItems =>
      $$CachedTemplateItemsTableTableManager(_db, _db.cachedTemplateItems);
  $$CachedTemplateItemFlagsTableTableManager get cachedTemplateItemFlags =>
      $$CachedTemplateItemFlagsTableTableManager(
        _db,
        _db.cachedTemplateItemFlags,
      );
  $$CachedTemplateItemRefsTableTableManager get cachedTemplateItemRefs =>
      $$CachedTemplateItemRefsTableTableManager(
        _db,
        _db.cachedTemplateItemRefs,
      );
  $$CachedTemplateItemEstimatesTableTableManager
  get cachedTemplateItemEstimates =>
      $$CachedTemplateItemEstimatesTableTableManager(
        _db,
        _db.cachedTemplateItemEstimates,
      );
  $$CachedTemplateDependenciesTableTableManager
  get cachedTemplateDependencies =>
      $$CachedTemplateDependenciesTableTableManager(
        _db,
        _db.cachedTemplateDependencies,
      );
  $$CachedPhotosTableTableManager get cachedPhotos =>
      $$CachedPhotosTableTableManager(_db, _db.cachedPhotos);
  $$LocalIdMapTableTableManager get localIdMap =>
      $$LocalIdMapTableTableManager(_db, _db.localIdMap);
  $$SyncMetaTableTableManager get syncMeta =>
      $$SyncMetaTableTableManager(_db, _db.syncMeta);
  $$SyncQueueTableTableManager get syncQueue =>
      $$SyncQueueTableTableManager(_db, _db.syncQueue);
}
