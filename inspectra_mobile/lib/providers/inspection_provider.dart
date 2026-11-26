import 'package:flutter/foundation.dart';
import 'package:inspectra_mobile/models/inspection_models.dart';
import 'package:inspectra_mobile/services/http_client.dart';

class InspectionProvider extends ChangeNotifier {
  List<Inspection> _inspections = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Inspection> get inspections => _inspections;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Inspection> get inProgressInspections => 
    _inspections.where((i) => i.status == 'in_progress').toList();
  
  List<Inspection> get completedInspections => 
    _inspections.where((i) => i.status == 'completed' || i.status == 'submitted').toList();

  Future<void> loadInspections() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService.instance.get('/inspections', queryParameters: {
        'skip': 0,
        'limit': 50,
      });

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final items = data['items'] as List? ?? [];
        _inspections = items
            .map((json) => Inspection.fromJson(json))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Load inspections error: $e');
      }
      _errorMessage = 'Не удалось загрузить инспекции';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<Inspection?> createInspection({
    required String enterpriseId,
    required List<String> checklistTypes,
    String? workOrderNo,
    String? inspectorId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.instance.post(
        '/inspections',
        data: {
          'enterprise_id': enterpriseId,
          'department_id': null,
          'primary_inspector_id': inspectorId ?? '',
          'secondary_inspector_id': null,
          'work_order_no': workOrderNo,
          'checklist_types': checklistTypes,
          'source': 'mobile',
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final inspection = Inspection.fromJson(data);
        _inspections.insert(0, inspection);
        notifyListeners();
        return inspection;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Create inspection error: $e');
      }
      _errorMessage = 'Не удалось создать инспекцию';
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }

  Future<bool> updateInspectionStatus(String inspectionId, String status) async {
    try {
      final response = await ApiService.instance.patch(
        '/inspections/$inspectionId',
        data: {'status': status},
      );

      if (response.statusCode == 200) {
        final index = _inspections.indexWhere((i) => i.id == inspectionId);
        if (index >= 0) {
          _inspections[index] = _inspections[index].copyWith(status: status);
          notifyListeners();
        }
        return true;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Update inspection status error: $e');
      }
    }
    return false;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

extension on Inspection {
  Inspection copyWith({String? status}) {
    return Inspection(
      id: id,
      enterpriseId: enterpriseId,
      departmentId: departmentId,
      primaryInspectorId: primaryInspectorId,
      secondaryInspectorId: secondaryInspectorId,
      workOrderNo: workOrderNo,
      checklistTypes: checklistTypes,
      status: status ?? this.status,
      startedAt: startedAt,
      completedAt: completedAt,
      submittedAt: submittedAt,
      createdAt: createdAt,
      score: score,
      violationsCount: violationsCount,
      source: source,
    );
  }
}
