import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:inspectra_mobile/providers/checklist_provider.dart';
import 'package:inspectra_mobile/screens/checklist_screen.dart';

class ChecklistListScreen extends StatelessWidget {
  const ChecklistListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Чек-листы'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<ChecklistProvider>().loadChecklists();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<ChecklistProvider>().loadChecklists();
        },
        child: Consumer<ChecklistProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && provider.checklists.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (provider.checklists.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.checklist_rounded, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'Нет чек-листов',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.checklists.length,
              itemBuilder: (context, index) {
                final checklist = provider.checklists[index];
                return _ChecklistCard(checklist: checklist);
              },
            );
          },
        ),
      ),
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  final dynamic checklist;

  const _ChecklistCard({required this.checklist});

  @override
  Widget build(BuildContext context) {
    final totalItems = checklist.sections.fold<int>(
      0,
      (sum, section) => sum + section.items.length,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChecklistScreen(
                checklistId: checklist.id,
                checklistName: checklist.name,
                sections: checklist.sections,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: checklist.isActive
                      ? const Color(0xFF1B73E8).withOpacity(0.1)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.checklist_rounded,
                  color: checklist.isActive ? const Color(0xFF1B73E8) : Colors.grey,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      checklist.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Chip(
                          label: Text(
                            checklist.type,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          backgroundColor: const Color(0xFF1B73E8).withOpacity(0.1),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${checklist.sections.length} сек. • $totalItems вопр.',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!checklist.isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'v${checklist.version}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
