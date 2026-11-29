import 'package:flutter/foundation.dart';
import 'package:inspectra_mobile/models/checklist_models.dart';
import 'package:inspectra_mobile/services/http_client.dart';

class ChecklistProvider extends ChangeNotifier {
  List<Checklist> _checklists = [];
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, List<ItemAnswer>> _answers = {};
  String? _currentInspectionId;
  String? _currentChecklistType;
  String? _currentInspectionChecklistId;

  List<Checklist> get checklists => _checklists;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, List<ItemAnswer>> get answers => _answers;
  String? get currentInspectionId => _currentInspectionId;
  String? get currentChecklistType => _currentChecklistType;
  String? get currentInspectionChecklistId => _currentInspectionChecklistId;

  Future<void> loadChecklists() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService.instance.get('/checklists/', queryParameters: {
        'skip': 0,
        'limit': 100,
      });

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final items = data['items'] as List? ?? [];
        _checklists = items
            .map((json) => Checklist.fromJson(json))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Load checklists error: $e');
      }
      _errorMessage = 'Не удалось загрузить чек-листы';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> startInspection({
    required String inspectionId,
    required String inspectionChecklistId,
    required String checklistType,
  }) async {
    _currentInspectionId = inspectionId;
    _currentInspectionChecklistId = inspectionChecklistId;
    _currentChecklistType = checklistType;
    _answers.clear();
    notifyListeners();
  }

  void setAnswer(String checklistId, ItemAnswer answer) {
    _answers[checklistId] ??= [];
    
    final existingIndex = _answers[checklistId]!.indexWhere(
      (a) => a.checklistItemId == answer.checklistItemId,
    );
    
    if (existingIndex >= 0) {
      _answers[checklistId]![existingIndex] = answer;
    } else {
      _answers[checklistId]!.add(answer);
    }
    
    notifyListeners();
  }

  ItemAnswer? getAnswer(String checklistId, String itemId) {
    final answers = _answers[checklistId];
    if (answers == null) return null;
    return answers.firstWhere(
      (a) => a.checklistItemId == itemId,
      orElse: () => ItemAnswer(
        checklistItemId: itemId,
        status: AnswerStatus.na,
        naSubtype: null,
      ),
    );
  }

  int getAnsweredCount(String checklistId) {
    return (_answers[checklistId] ?? []).length;
  }

  int getTotalItemCount(String checklistId) {
    final checklist = _checklists.firstWhere(
      (c) => c.id == checklistId,
      orElse: () => Checklist(
        id: '', name: '', type: '', version: 1, isActive: true, createdAt: DateTime.now(), sections: [],
      ),
    );
    
    int count = 0;
    for (final section in checklist.sections) {
      count += section.items.length;
    }
    return count;
  }

  bool isChecklistComplete(String checklistId) {
    final answered = getAnsweredCount(checklistId);
    final total = getTotalItemCount(checklistId);
    return answered > 0 && answered == total;
  }

  Future<bool> submitInspection() async {
    if (_currentInspectionId == null || _currentInspectionChecklistId == null) {
      _errorMessage = 'Инспекция не начата';
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      // Собираем все ответы
      final allAnswers = <Map<String, dynamic>>[];
      for (final entry in _answers.entries) {
        for (final answer in entry.value) {
          allAnswers.add({
            'checklist_item_id': answer.checklistItemId,
            'status': answer.status.value,
            if (answer.naSubtype != null) 'na_subtype': answer.naSubtype,
            if (answer.comment != null) 'comment': answer.comment,
          });
        }
      }

      if (allAnswers.isEmpty) {
        _errorMessage = 'Нет ответов для отправки';
        return false;
      }

      // Отправляем через sync endpoint
      final response = await ApiService.instance.post(
        '/inspections/$_currentInspectionId/sync',
        data: {
          'inspection_checklist_id': _currentInspectionChecklistId,
          'answers': allAnswers,
        },
      );

      if (response.statusCode == 200) {
        _answers.clear();
        return true;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Submit inspection error: $e');
      }
      _errorMessage = 'Не удалось отправить результаты: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void resetInspection() {
    _currentInspectionId = null;
    _currentInspectionChecklistId = null;
    _currentChecklistType = null;
    _answers.clear();
    notifyListeners();
  }
}
