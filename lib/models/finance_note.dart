import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'finance_note.g.dart';

@HiveType(typeId: 0)
class FinanceNote {
  @HiveField(0)
  final String title;

  @HiveField(1)
  final String tag; // 'Income', 'Expense', or 'Reminder'

  @HiveField(2)
  final DateTime createdAt;

  @HiveField(3)
  final double? amount; // Optional

  @HiveField(4)
  final DateTime? reminderDate; // Optional

  FinanceNote({
    required this.title,
    required this.tag,
    required this.createdAt,
    this.amount,
    this.reminderDate,
  });

  static Color getTagColor(String tag) {
    switch (tag) {
      case 'Income':
        return const Color(0xFF4CAF50);
      case 'Expense':
        return const Color(0xFFE53935);
      case 'Reminder':
        return const Color(0xFFFFC107);
      default:
        return const Color(0xFF9E9E9E);
    }
  }

  static Icon getTagIcon(String tag) {
    switch (tag) {
      case 'Income':
        return const Icon(Icons.arrow_upward, color: Colors.white, size: 16);
      case 'Expense':
        return const Icon(Icons.arrow_downward, color: Colors.white, size: 16);
      case 'Reminder':
        return const Icon(Icons.notifications, color: Colors.white, size: 16);
      default:
        return const Icon(Icons.note, color: Colors.white, size: 16);
    }
  }

  String getFormattedAmount() {
    if (amount == null) return 'No amount';
    return '\$${amount!.toStringAsFixed(2)}';
  }
}
