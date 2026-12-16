import 'package:flutter/material.dart';

import '../data/models/inspection.dart';

/// Единый блок реквизитов инспекции для карточек и шапки:
/// предприятие, подразделение, место производства работ и подрядчик.
class InspectionRequisites extends StatelessWidget {
  const InspectionRequisites({
    super.key,
    required this.inspection,
    this.style,
  });

  final Inspection inspection;
  final TextStyle? style;

  static List<String> linesOf(Inspection inspection) {
    final enterprise = (inspection.enterpriseName ?? '').trim();
    final department = (inspection.departmentName ?? '').trim();
    final workplace = (inspection.workplace ?? '').trim();
    final contractor = (inspection.contractorOrganizationName ?? '').trim();
    return [
      enterprise.isNotEmpty ? enterprise : '—',
      department.isNotEmpty ? department : '—',
      workplace.isNotEmpty ? workplace : '—',
      if (inspection.contractorOrganizationId != null)
        contractor.isNotEmpty ? contractor : '—',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ??
        TextStyle(
          fontSize: 12,
          height: 1.35,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: linesOf(inspection)
          .map((line) => Text(line, style: effectiveStyle))
          .toList(),
    );
  }
}
