import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/competition.dart';

class CompetitionCard extends StatelessWidget {
  final Competition competition;
  final VoidCallback onTap;

  const CompetitionCard({
    super.key,
    required this.competition,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm');
    final totalCatches = competition.catches.length;
    final totalWeight = competition.catches.fold<double>(
      0.0,
      (sum, c) => sum + c.weight,
    );

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      competition.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(competition.isActive ? 'Активно' : 'Завершено'),
                    backgroundColor: competition.isActive
                        ? Colors.green[100]
                        : Colors.grey[300],
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color: competition.isActive
                          ? Colors.green[800]
                          : Colors.grey[700],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.people, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${competition.participants.length} участников',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.set_meal, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '$totalCatches уловов',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  if (totalWeight > 0) ...[
                    const SizedBox(width: 16),
                    Icon(Icons.scale, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      '${totalWeight.toStringAsFixed(1)} г',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    dateFormat.format(competition.startDate),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
