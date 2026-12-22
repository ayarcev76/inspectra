/// Доменные константы, повторяющие логику веб-интерфейса.
class AppConstants {
  AppConstants._();

  /// Коды «Работ повышенной опасности» — из них формируются чек-листы.
  /// Совпадает с `DANGEROUS_WORK_CODES` в веб-интерфейсе.
  static const List<String> dangerousWorkCodes = [
    'repair',
    'hot_work',
    'work_at_height',
    'gas_dangerous',
    'earth_work',
    'lifting',
    'electrical',
  ];

  /// Человекочитаемые названия типов чек-листов.
  static const Map<String, String> checklistTypeLabels = {
    'repair': 'Ремонтное',
    'hot_work': 'Открытый огонь',
    'work_at_height': 'На высоте',
    'gas_dangerous': 'Газоопасные',
    'earth_work': 'Земляные работы',
    'lifting': 'Грузоподъёмные',
    'electrical': 'Электробезопасность',
    'workspace': 'Рабочее место',
  };

  /// Названия нарядов-допусков по видам работ (как в веб-интерфейсе).
  static const Map<String, String> workPermitTypeLabels = {
    'repair': 'Ремонтные работы',
    'hot_work': 'Огневые работы',
    'gas_dangerous': 'Газоопасные работы',
    'work_at_height': 'Работы на высоте',
    'earth_work': 'Земляные работы',
    'lifting': 'Погрузочно-разгрузочные работы',
    'electrical': 'Электромонтажные работы',
    'workspace': 'Рабочее место',
  };

  static const Map<String, String> inspectionStatusLabels = {
    'draft': 'Черновик',
    'in_progress': 'В работе',
    'completed': 'Завершена',
    'archived': 'Архив',
  };

  static const Map<String, String> naSubtypeLabels = {
    'not_required': 'Не требуется',
    'no_data': 'Нет данных',
    'cannot_check': 'Невозможно проверить',
  };

  static const Map<String, String> scopeLabels = {
    'admin': 'Администратор',
    'organization': 'Организация',
    'enterprise': 'Предприятие',
    'department': 'Подразделение',
  };

  static String checklistTypeLabel(String code) =>
      checklistTypeLabels[code] ?? code;

  static String workPermitTypeLabel(String code) =>
      workPermitTypeLabels[code] ?? checklistTypeLabel(code);

  static String statusLabel(String status) =>
      inspectionStatusLabels[status] ?? status;

  static String scopeLabel(String scope) => scopeLabels[scope] ?? scope;
}
