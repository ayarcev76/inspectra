import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_services.dart';
import '../../core/router/route_observer.dart';
import '../../data/models/checklist_type.dart';
import '../../data/models/organization.dart';
import '../../data/models/user.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../data/repositories/organizations_repository.dart';
import '../auth/auth_provider.dart';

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
  List<ChecklistType> _checklistTypes = [];

  String? _organizationId;
  String? _enterpriseId;
  String? _departmentId;
  final Set<String> _selectedTypes = {};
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
      final enterprises = await _orgRepo.getEnterprises();
      final types = await _orgRepo.getChecklistTypes();

      // Фильтрация предприятий по доступу пользователя (scope).
      final scoped = _applyEnterpriseScope(enterprises, user);

      List<Organization> organizations = [];
      if (user?.isAdmin == true) {
        try {
          organizations = await _orgRepo.getOrganizations();
        } catch (_) {
          organizations = [];
        }
      }

      if (!mounted) return;
      setState(() {
        _enterprises = scoped;
        _checklistTypes = types;
        _organizations = organizations;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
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
      final deps = await _orgRepo.getDepartments(id);
      if (!mounted) return;
      setState(() => _departments = deps);
    } catch (_) {
      // Игнорируем — подразделение необязательно.
    }
  }

  Future<void> _submit() async {
    if (_enterpriseId == null) {
      setState(() => _error = 'Выберите предприятие');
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
      final inspection = await _inspRepo.createInspection(
        enterpriseId: _enterpriseId!,
        departmentId: _departmentId,
        checklistTypes: checklistTypes,
        workplace: _workplaceController.text.trim().isEmpty
            ? null
            : _workplaceController.text.trim(),
      );
      // Явная точка синхронизации: отправляем накопленные локальные данные.
      // Если связи нет — запрос отложится до её появления.
      final online = services.connectivity.online;
      unawaited(services.syncService.requestSync());
      if (!mounted) return;
      if (!online) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Сохранено локально. Синхронизация выполнится при появлении связи',
            ),
          ),
        );
      }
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
                ..._checklistTypes
                    .where((t) =>
                        AppConstants.dangerousWorkCodes.contains(t.code))
                    .map((t) => CheckboxListTile(
                          value: _selectedTypes.contains(t.code),
                          title: Text(AppConstants.checklistTypeLabel(t.code)),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (checked) => setState(() {
                            if (checked == true) {
                              _selectedTypes.add(t.code);
                            } else {
                              _selectedTypes.remove(t.code);
                            }
                          }),
                        )),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add),
                  label: Text(_submitting ? 'Создание…' : 'Создать инспекцию'),
                ),
              ],
            ),
    );
  }
}
