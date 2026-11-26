import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:inspectra_mobile/providers/inspection_provider.dart';

class InspectionsListScreen extends StatelessWidget {
  const InspectionsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Инспекции'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<InspectionProvider>().loadInspections();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<InspectionProvider>().loadInspections();
        },
        child: Consumer<InspectionProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && provider.inspections.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (provider.inspections.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'Нет инспекций',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Создайте новую инспекцию',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.inspections.length,
              itemBuilder: (context, index) {
                final inspection = provider.inspections[index];
                return _InspectionCard(inspection: inspection);
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showNewInspectionDialog(context);
        },
        icon: const Icon(Icons.add),
        label: const Text('Новая'),
      ),
    );
  }

  void _showNewInspectionDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Новая инспекция'),
        content: const Text('Функция создания инспекции будет добавлена позже.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _InspectionCard extends StatelessWidget {
  final dynamic inspection;

  const _InspectionCard({required this.inspection});

  @override
  Widget build(BuildContext context) {
    final statusColors = {
      'draft': Colors.grey,
      'in_progress': Colors.orange,
      'completed': Colors.green,
      'submitted': Colors.blue,
      'closed': Colors.grey,
    };

    final statusLabels = {
      'draft': 'Черновик',
      'in_progress': 'В процессе',
      'completed': 'Завершена',
      'submitted': 'Отправлена',
      'closed': 'Закрыта',
    };

    final color = statusColors[inspection.status] ?? Colors.grey;
    final label = statusLabels[inspection.status] ?? inspection.status;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          // Navigate to inspection details
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      inspection.status == 'in_progress'
                          ? Icons.hourglass_bottom
                          : Icons.assignment,
                      color: color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inspection.checklistTypes.join(' • '),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${inspection.createdAt.day}.${inspection.createdAt.month}.${inspection.createdAt.year}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (inspection.workOrderNo != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Наряд: ${inspection.workOrderNo}',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 13,
                  ),
                ),
              ],
              if (inspection.violationsCount != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.warning_amber, size: 16, color: Colors.red.shade400),
                    const SizedBox(width: 4),
                    Text(
                      'Нарушений: ${inspection.violationsCount}',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    if (inspection.score != null) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.star, size: 16, color: Colors.amber.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Баллы: ${inspection.score}',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
