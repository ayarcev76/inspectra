import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:inspectra_mobile/providers/checklist_provider.dart';
import 'package:inspectra_mobile/models/checklist_models.dart';

class ChecklistScreen extends StatefulWidget {
  final String checklistId;
  final String checklistName;
  final List<ChecklistSection> sections;

  const ChecklistScreen({
    super.key,
    required this.checklistId,
    required this.checklistName,
    required this.sections,
  });

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  int get answeredCount {
    return context.read<ChecklistProvider>().getAnsweredCount(widget.checklistId);
  }

  int get totalCount {
    int count = 0;
    for (final section in widget.sections) {
      count += section.items.length;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.checklistName,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              '$answeredCount / $totalCount',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ),
        actions: [
          if (answeredCount == totalCount && totalCount > 0)
            ElevatedButton(
              onPressed: () => _showSubmitDialog(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text(
                'Отправить',
                style: TextStyle(fontSize: 13),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          LinearProgressIndicator(
            value: totalCount > 0 ? answeredCount / totalCount : 0,
            minHeight: 4,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1B73E8)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.sections.length,
              itemBuilder: (context, sectionIndex) {
                final section = widget.sections[sectionIndex];
                return _SectionCard(
                  section: section,
                  checklistId: widget.checklistId,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showSubmitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Отправить результаты?'),
        content: const Text('Вы уверены, что хотите завершить и отправить результаты проверки?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<ChecklistProvider>().submitInspection();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Результаты отправлены'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Отправить'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final ChecklistSection section;
  final String checklistId;

  const _SectionCard({
    required this.section,
    required this.checklistId,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChecklistProvider>();
    final answeredCount = provider.getAnsweredCount(checklistId);
    final totalCount = section.items.length;
    final progress = totalCount > 0 ? answeredCount / totalCount : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 24,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B73E8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (section.description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          section.description!,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '$answeredCount/$totalCount',
                  style: TextStyle(
                    color: progress == 1.0 ? Colors.green : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          // Items
          ...section.items.asMap().entries.map((entry) {
            final item = entry.value;
            final answer = provider.getAnswer(checklistId, item.id);
            final isLast = entry.key == section.items.length - 1;
            
            return Column(
              children: [
                _ChecklistItemCard(
                  item: item,
                  answer: answer,
                  onChanged: (newAnswer) {
                    provider.setAnswer(checklistId, newAnswer);
                  },
                ),
                if (!isLast)
                  const Divider(height: 1, indent: 60),
              ],
            );
          }).toList(),
        ],
      ),
    );
  }
}

class _ChecklistItemCard extends StatelessWidget {
  final ChecklistItem item;
  final ItemAnswer? answer;
  final void Function(ItemAnswer) onChanged;

  const _ChecklistItemCard({
    required this.item,
    this.answer,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = answer?.status == AnswerStatus.fail
        ? Colors.red
        : answer?.status == AnswerStatus.pass
            ? Colors.green
            : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: statusColor ?? Colors.grey.shade300,
                  shape: BoxShape.circle,
                ),
                child: statusColor != null
                    ? const Icon(
                        Icons.check,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.question,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    if (item.category != null) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        children: [
                          Chip(
                            label: Text(
                              item.category!,
                              style: const TextStyle(fontSize: 10),
                            ),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          ),
                          if (item.estimatedSeconds != null)
                            Chip(
                              label: Text(
                                '~${item.estimatedSeconds}s',
                                style: const TextStyle(fontSize: 10),
                              ),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Answer buttons
          Row(
            children: [
              Expanded(
                child: _AnswerButton(
                  label: 'Да',
                  icon: Icons.check_circle_outline,
                  color: Colors.green,
                  isSelected: answer?.status == AnswerStatus.pass,
                  onTap: () {
                    onChanged(ItemAnswer(
                      checklistItemId: item.id,
                      status: AnswerStatus.pass,
                    ));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _AnswerButton(
                  label: 'Нет',
                  icon: Icons.cancel_outlined,
                  color: Colors.red,
                  isSelected: answer?.status == AnswerStatus.fail,
                  onTap: () {
                    onChanged(ItemAnswer(
                      checklistItemId: item.id,
                      status: AnswerStatus.fail,
                      comment: item.grossViolation == true ? 'Грубое нарушение' : null,
                    ));
                  },
                ),
              ),
              if (item.allowNa == true) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _AnswerButton(
                    label: 'Н/Д',
                    icon: Icons.remove_circle_outline,
                    color: Colors.orange,
                    isSelected: answer?.status == AnswerStatus.na,
                    onTap: () {
                      onChanged(ItemAnswer(
                        checklistItemId: item.id,
                        status: AnswerStatus.na,
                        naSubtype: 'not_required',
                      ));
                    },
                  ),
                ),
              ],
            ],
          ),
          // Comment field for fail answers
          if (answer?.status == AnswerStatus.fail && answer?.comment == null) ...[
            const SizedBox(height: 12),
            TextField(
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Комментарий к нарушению',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.all(12),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              onChanged: (comment) {
                onChanged(ItemAnswer(
                  checklistItemId: item.id,
                  status: AnswerStatus.fail,
                  comment: comment.isEmpty ? null : comment,
                ));
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnswerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? color : Colors.grey.shade100,
        foregroundColor: isSelected ? Colors.white : Colors.grey.shade700,
        elevation: isSelected ? 2 : 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: isSelected ? BorderSide.none : BorderSide(color: Colors.grey.shade300),
        ),
      ),
    );
  }
}
