import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/checklist_type.dart';
import '../../data/models/inspection.dart';
import '../../data/models/organization.dart';
import '../../data/models/user.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../data/repositories/organizations_repository.dart';
import '../../widgets/app_header.dart';
import '../auth/auth_provider.dart';

/// Метаданные (иконка + акцентный цвет) для «Работ повышенной опасности».
class _WorkTypeStyle {
  const _WorkTypeStyle({required this.asset, required this.color});
  final String asset;
  final Color color;
}

/// Виды работ, для которых обязательно оформляется наряд-допуск.
const _workPermitLabels = <String, String>{
  'repair': 'ремонтные работы',
  'hot_work': 'огневые работы',
  'gas_dangerous': 'газоопасные работы',
  'work_at_height': 'работы на высоте',
  'earth_work': 'земляные работы',
};

class _WorkPermitState {
  final TextEditingController numberController = TextEditingController();
  final TextEditingController dateController = TextEditingController();
  DateTime? issuedAt;
  bool absent = false;

  void dispose() {
    numberController.dispose();
    dateController.dispose();
  }
}

const _workTypeStyles = <String, _WorkTypeStyle>{
  'repair': _WorkTypeStyle(asset: 'assets/work-icons/icon-repair.jpg', color: Color(0xFF1E88E5)),
  'hot_work': _WorkTypeStyle(asset: 'assets/work-icons/icon-fire.jpg', color: Color(0xFFF57C00)),
  'work_at_height': _WorkTypeStyle(asset: 'assets/work-icons/icon-height.jpg', color: Color(0xFF00897B)),
  'gas_dangerous': _WorkTypeStyle(asset: 'assets/work-icons/icon-gas.png', color: Color(0xFF5E35B1)),
  'earth_work': _WorkTypeStyle(asset: 'assets/work-icons/icon-earth.jpg', color: Color(0xFF795548)),
  'lifting': _WorkTypeStyle(asset: 'assets/work-icons/icon-lifting.jpg', color: Color(0xFF3949AB)),
  'electrical': _WorkTypeStyle(asset: 'assets/work-icons/icon-electrical.jpg', color: Color(0xFFEF6C00)),
};

/// Экран создания инспекции (повторяет веб-флоу инспектора).
///
/// Выбор Организация → Предприятие → Подразделение фильтруется по scope
/// пользователя; далее выбираются «Работы повышенной опасности» (типы чек-листов).
class InspectionCreateScreen extends StatefulWidget {
  const InspectionCreateScreen({super.key});

  @override
  State<InspectionCreateScreen> createState() => _InspectionCreateScreenState();
}

class _InspectionCreateScreenState extends State<InspectionCreateScreen>
    with RefreshOnShowMixin<InspectionCreateScreen> {
  late final OrganizationsRepository _orgRepo;
  late final InspectionsRepository _inspRepo;

  bool _loading = true;
  bool _submitting = false;
  String? _error;

  List<Organization> _organizations = [];
  List<Enterprise> _enterprises = [];
  List<SubDepartment> _departments = [];
  List<ContractorOrganization> _contractors = [];
  List<ChecklistType> _checklistTypes = [];
  Set<String> _availableTypeCodes = {};

  String? _organizationId;
  String? _enterpriseId;
  String? _departmentId;
  bool _isContractorWork = false;
  String? _contractorId;
  int _contractorFieldVersion = 0;
  final Set<String> _selectedTypes = {};
  final Map<String, _WorkPermitState> _permits = {};
  final _workplaceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _orgRepo = AppServices.instance.organizationsRepository;
    _inspRepo = AppServices.instance.inspectionsRepository;
    _load();
  }

  @override
  void dispose() {
    _workplaceController.dispose();
    for (final permit in _permits.values) {
      permit.dispose();
    }
    super.dispose();
  }

  @override
  void onScreenShown() {
    _load(showLoading: false);
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final user = context.read<AuthProvider>().user;

      // Офлайн-первый режим: форма открывается сразу на локальном кэше,
      // без ожидания сетевых запросов и их таймаутов.
      final enterprises = await _orgRepo.getEnterprises(allowNetwork: false);
      final types = await _orgRepo.getChecklistTypes(allowNetwork: false);
      final availableTypeCodes = await AppServices.instance.database
          .activeTemplateTypeCodes();
      final scoped = _applyEnterpriseScope(enterprises, user);

      List<Organization> organizations = [];
      if (user?.isAdmin == true) {
        organizations = await _orgRepo.getOrganizations(allowNetwork: false);
      }
      final contractors = await _orgRepo.getContractors(allowNetwork: false);

      if (!mounted) return;
      setState(() {
        _enterprises = scoped;
        _checklistTypes = types;
        _availableTypeCodes = availableTypeCodes;
        _organizations = organizations;
        _contractors = contractors;
        _loading = false;
      });

      // Обновляем справочники в фоне только при наличии сети.
      if (AppServices.instance.connectivity.online) {
        unawaited(_refreshReferenceData(user));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  /// Фоновое обновление справочников после открытия формы.
  Future<void> _refreshReferenceData(User? user) async {
    try {
      final enterprises = await _orgRepo.getEnterprises(forceRefresh: true);
      final types = await _orgRepo.getChecklistTypes(forceRefresh: true);
      final availableTypeCodes = await AppServices.instance.database
          .activeTemplateTypeCodes();
      final organizations = user?.isAdmin == true
          ? await _orgRepo.getOrganizations(forceRefresh: true)
          : <Organization>[];
      final contractors = await _orgRepo.getContractors(forceRefresh: true);
      if (!mounted) return;
      setState(() {
        _enterprises = _applyEnterpriseScope(enterprises, user);
        _checklistTypes = types;
        _availableTypeCodes = availableTypeCodes;
        _organizations = organizations;
        _contractors = contractors;
      });
    } catch (_) {
      // Оставляем данные из локального кэша.
    }
  }

  /// Отфильтровать предприятия по scope пользователя.
  List<Enterprise> _applyEnterpriseScope(List<Enterprise> all, User? user) {
    if (user == null) return all;
    switch (user.scopeLevel) {
      case 'admin':
        return all;
      case 'organization':
        if (user.organizationId == null) return all;
        return all
            .where((e) => e.organizationId == user.organizationId)
            .toList();
      case 'enterprise':
      case 'department':
        if (user.enterpriseId == null) return all;
        return all.where((e) => e.id == user.enterpriseId).toList();
      default:
        return all;
    }
  }

  /// Предприятия, доступные при выбранной организации (для admin).
  List<Enterprise> get _visibleEnterprises {
    if (_organizationId == null) return _enterprises;
    return _enterprises
        .where((e) => e.organizationId == _organizationId)
        .toList();
  }

  Future<void> _onEnterpriseChanged(String? id) async {
    setState(() {
      _enterpriseId = id;
      _departmentId = null;
      _departments = [];
    });
    if (id == null) return;
    try {
      final cached = await _orgRepo.getDepartments(id, allowNetwork: false);
      if (!mounted || _enterpriseId != id) return;
      setState(() => _departments = cached);
      if (AppServices.instance.connectivity.online) {
        unawaited(_refreshDepartments(id));
      }
    } catch (_) {
      // Игнорируем — подразделение необязательно.
    }
  }

  Future<void> _refreshDepartments(String enterpriseId) async {
    try {
      final fresh = await _orgRepo.getDepartments(
        enterpriseId,
        forceRefresh: true,
      );
      if (!mounted || _enterpriseId != enterpriseId) return;
      setState(() => _departments = fresh);
    } catch (_) {
      // Оставляем кэш подразделений.
    }
  }

  Future<void> _openAddContractorDialog() async {
    final draft = await showDialog<_ContractorDraft>(
      context: context,
      builder: (_) => const _AddContractorDialog(),
    );
    if (draft == null) return;
    try {
      final created = await _orgRepo.createContractor(
        name: draft.name,
        inn: draft.inn,
        responsiblePerson: draft.responsiblePerson,
        phone: draft.phone,
        email: draft.email,
      );
      // Отправка на сервер запускается в фоне; офлайн операция останется
      // в очереди и выполнится при появлении связи.
      unawaited(
        AppServices.instance.syncService.requestSync().then<void>(
              (_) {},
              onError: (_) {},
            ),
      );
      if (!mounted) return;
      setState(() {
        _contractors = [..._contractors, created]
          ..sort((a, b) => a.name.compareTo(b.name));
        _contractorId = created.id;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  String _formatPermitDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  Future<void> _pickPermitDate(_WorkPermitState permit) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: permit.issuedAt ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      permit.issuedAt = picked;
      permit.dateController.text = _formatPermitDate(picked);
    });
  }

  void _toggleWorkType(String code) {
    if (!_selectedTypes.contains(code) && !_availableTypeCodes.contains(code)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Будет доступно позже')),
        );
      return;
    }
    setState(() {
      if (_selectedTypes.contains(code)) {
        _selectedTypes.remove(code);
        _permits.remove(code)?.dispose();
      } else {
        _selectedTypes.add(code);
        if (_workPermitLabels.containsKey(code)) {
          _permits.putIfAbsent(code, () => _WorkPermitState());
        }
      }
    });
  }

  Future<void> _submit() async {
    if (_enterpriseId == null) {
      setState(() => _error = 'Выберите предприятие');
      return;
    }
    if (_isContractorWork && _contractorId == null) {
      setState(() => _error = 'Выберите подрядную организацию');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final services = AppServices.instance;
      final checklistTypes = _selectedTypes.isEmpty
          ? <String>['workspace']
          : _selectedTypes.toList();
      ContractorOrganization? selectedContractor;
      if (_isContractorWork && _contractorId != null) {
        for (final c in _contractors) {
          if (c.id == _contractorId) {
            selectedContractor = c;
            break;
          }
        }
      }
      final workPermits = <InspectionWorkPermit>[];
      for (final code in _selectedTypes) {
        if (!_workPermitLabels.containsKey(code)) continue;
        final permit = _permits[code];
        if (permit == null) continue;
        String? permitNumber;
        if (permit.absent) {
          permitNumber = 'Не представлен';
        } else {
          final value = permit.numberController.text.trim();
          permitNumber = value.isEmpty ? null : value;
        }
        String? issuedAt;
        if (!permit.absent && permit.issuedAt != null) {
          final d = permit.issuedAt!;
          issuedAt =
              '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        }
        workPermits.add(
          InspectionWorkPermit(
            checklistTypeCode: code,
            permitNumber: permitNumber,
            permitIssuedAt: issuedAt,
            isAbsent: permit.absent,
          ),
        );
      }
      final inspection = await _inspRepo.createInspection(
        enterpriseId: _enterpriseId!,
        departmentId: _departmentId,
        contractorOrganizationId:
            _isContractorWork ? _contractorId : null,
        contractorOrganizationName: selectedContractor?.name,
        workPermits: workPermits,
        checklistTypes: checklistTypes,
        workplace: _workplaceController.text.trim().isEmpty
            ? null
            : _workplaceController.text.trim(),
      );
      // Явная точка синхронизации: отправляем накопленные локальные данные.
      // Если связи нет — запрос отложится до её появления.
      unawaited(services.syncService.requestSync());
      if (!mounted) return;
      context.pop(true);
      context.push('/inspections/${inspection.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _submitting = false;
      });
    }
  }

  List<Widget> _buildWorkPermits(BuildContext context) {
    final codes = _selectedTypes
        .where((code) => _workPermitLabels.containsKey(code))
        .toList();
    if (codes.isEmpty) return const [];
    return [
      const SizedBox(height: 20),
      Text(
        'Наряды-допуски',
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      ...codes.map((code) {
        final permit = _permits[code];
        if (permit == null) return const SizedBox.shrink();
        final accent = permit.absent
            ? const Color(0xFFB26A00)
            : const Color(0xFF1565C0);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: permit.absent
                ? const Color(0xFFFFF3CD)
                : const Color(0xFFEAF3FC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: permit.absent
                  ? const Color(0xFFF0D9A0)
                  : const Color(0xFFCFE3F7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Проверьте наличие на рабочем месте наряда-допуска на ${_workPermitLabels[code]}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: permit.numberController,
                enabled: !permit.absent,
                decoration: const InputDecoration(
                  labelText: 'Номер наряда-допуска',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: permit.dateController,
                enabled: !permit.absent,
                readOnly: true,
                onTap: () => _pickPermitDate(permit),
                decoration: const InputDecoration(
                  labelText: 'Дата выдачи',
                  hintText: 'дд.мм.гггг',
                  isDense: true,
                  suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                ),
              ),
              CheckboxListTile(
                value: permit.absent,
                onChanged: (v) {
                  final absent = v ?? false;
                  setState(() {
                    permit.absent = absent;
                    if (absent) {
                      permit.numberController.text = 'Не представлен';
                      permit.issuedAt = null;
                      permit.dateController.clear();
                    } else if (permit.numberController.text ==
                        'Не представлен') {
                      permit.numberController.clear();
                    }
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Наряд-допуск отсутствует',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Новая инспекция')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                const AppHeader(
                  icon: Icons.add_circle_outline,
                  title: 'Новая инспекция',
                  subtitle:
                      'Заполните данные о месте проведения работ и выберите их виды.',
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_error!),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_organizations.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _organizationId,
                    decoration: const InputDecoration(labelText: 'Организация'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Не выбрано')),
                      ..._organizations.map(
                        (o) => DropdownMenuItem(value: o.id, child: Text(o.name)),
                      ),
                    ],
                    onChanged: (v) => setState(() {
                      _organizationId = v;
                      _enterpriseId = null;
                      _departmentId = null;
                      _departments = [];
                    }),
                  ),
                  const SizedBox(height: 16),
                ],
                DropdownButtonFormField<String>(
                  initialValue: _enterpriseId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Предприятие',
                    helperText: 'Список ограничен вашим уровнем доступа',
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Не выбрано')),
                    ..._visibleEnterprises.map(
                      (e) => DropdownMenuItem(value: e.id, child: Text(e.name)),
                    ),
                  ],
                  onChanged: _onEnterpriseChanged,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _departmentId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Подразделение'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Не выбрано')),
                    ..._departments.map(
                      (d) => DropdownMenuItem(value: d.id, child: Text(d.name)),
                    ),
                  ],
                  onChanged: _enterpriseId == null
                      ? null
                      : (v) => setState(() => _departmentId = v),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _workplaceController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Место производства работ',
                    hintText: 'Например: Цех №2, линия 5',
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: _isContractorWork
                        ? Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.05)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      CheckboxListTile(
                        value: _isContractorWork,
                        onChanged: (v) => setState(() {
                          _isContractorWork = v ?? false;
                          if (!_isContractorWork) _contractorId = null;
                        }),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text(
                          'Работа выполняется подрядной организацией',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      if (_isContractorWork)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(
                              '${_contractorId ?? 'none'}-$_contractorFieldVersion',
                            ),
                            initialValue: _contractorId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Подрядная организация',
                            ),
                            items: [
                              ..._contractors.map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text(
                                    c.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const DropdownMenuItem(
                                value: '__add__',
                                child: Text(
                                  '+ Добавить организацию в список',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                            onChanged: (v) {
                              if (v == '__add__') {
                                setState(() => _contractorFieldVersion++);
                                _openAddContractorDialog();
                              } else {
                                setState(() => _contractorId = v);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Работы повышенной опасности',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Отметьте виды работ — на их основе будут сформированы чек-листы. '
                  'Если ничего не выбрано, будет создан один чек-лист «Рабочее место».',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final dangerousTypes = _checklistTypes
                        .where((t) =>
                            AppConstants.dangerousWorkCodes.contains(t.code))
                        .toList();
                    const spacing = 10.0;
                    final cardWidth = (constraints.maxWidth - spacing) / 2;
                    const titleStyle = TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    );
                    final textScaler = MediaQuery.textScalerOf(context);
                    final textDirection = Directionality.of(context);
                    var maxTextHeight = 0.0;
                    for (final t in dangerousTypes) {
                      final painter = TextPainter(
                        text: TextSpan(text: t.name, style: titleStyle),
                        maxLines: 3,
                        textDirection: textDirection,
                        textScaler: textScaler,
                      )..layout(maxWidth: cardWidth - 16);
                      if (painter.height > maxTextHeight) {
                        maxTextHeight = painter.height;
                      }
                    }
                    // padding 14*2 + иконка 44 + отступ 8 + текст + рамка 2
                    final cardHeight = 28 + 44 + 8 + maxTextHeight + 2;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: dangerousTypes
                          .map((t) => _WorkTypeCard(
                                title: t.name,
                                style: _workTypeStyles[t.code],
                                width: cardWidth,
                                height: cardHeight,
                                selected: _selectedTypes.contains(t.code),
                                onTap: () => _toggleWorkType(t.code),
                              ))
                          .toList(),
                    );
                  },
                ),
                ..._buildWorkPermits(context),
                const SizedBox(height: 24),
                Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.accentGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryDark.withValues(alpha: 0.30),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add),
                    label:
                        Text(_submitting ? 'Создание…' : 'Создать инспекцию'),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ContractorDraft {
  const _ContractorDraft({
    required this.name,
    this.inn,
    this.responsiblePerson,
    this.phone,
    this.email,
  });

  final String name;
  final String? inn;
  final String? responsiblePerson;
  final String? phone;
  final String? email;
}

class _AddContractorDialog extends StatefulWidget {
  const _AddContractorDialog();

  @override
  State<_AddContractorDialog> createState() => _AddContractorDialogState();
}

class _AddContractorDialogState extends State<_AddContractorDialog> {
  final _nameController = TextEditingController();
  final _innController = TextEditingController();
  final _responsibleController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _innController.dispose();
    _responsibleController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String? _trimmed(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(
      _ContractorDraft(
        name: name,
        inn: _trimmed(_innController),
        responsiblePerson: _trimmed(_responsibleController),
        phone: _trimmed(_phoneController),
        email: _trimmed(_emailController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Новая подрядная организация'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Наименование организации *',
                hintText: 'ООО «Подрядчик»',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _innController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'ИНН'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _responsibleController,
              decoration:
                  const InputDecoration(labelText: 'Ответственный руководитель'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Телефон'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Электронная почта'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Добавить'),
        ),
      ],
    );
  }
}

/// Карточка выбора вида работ повышенной опасности (по аналогии с веб-интерфейсом).
class _WorkTypeCard extends StatelessWidget {
  const _WorkTypeCard({
    required this.title,
    required this.style,
    required this.width,
    required this.height,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final _WorkTypeStyle? style;
  final double width;
  final double height;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = style?.color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: width,
      height: height,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
            color: selected
                ? color.withValues(alpha: 0.10)
                : Colors.white,
            boxShadow: [
              BoxShadow(
                color: selected
                    ? color.withValues(alpha: 0.18)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: selected ? 10 : 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: style == null
                    ? Icon(Icons.engineering, color: color, size: 28)
                    : Image.asset(
                        style!.asset,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.engineering, color: color, size: 28),
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? color : Colors.grey.shade800,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
