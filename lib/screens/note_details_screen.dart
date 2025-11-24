import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/finance_note.dart';
import 'package:intl/intl.dart';

/// Displays full details of a selected finance note
/// Shows title, tag, creation date, amount, and reminder info
class NoteDetailsScreen extends StatefulWidget {
  final FinanceNote note;
  final VoidCallback? onNoteUpdated;

  const NoteDetailsScreen({super.key, required this.note, this.onNoteUpdated});

  @override
  State<NoteDetailsScreen> createState() => _NoteDetailsScreenState();
}

class _NoteDetailsScreenState extends State<NoteDetailsScreen> {
  late FinanceNote note;

  @override
  void initState() {
    super.initState();
    note = widget.note;
  }

  /// Check if reminder is expired
  bool get isReminderExpired {
    return note.tag == 'Reminder' && 
           note.reminderDate != null && 
           note.reminderDate!.isBefore(DateTime.now());
  }

  /// Convert reminder to income/expense
  void _convertReminder(String newTag) async {
    final box = Hive.box<FinanceNote>('finance_notes');
    
    // Find the note in the box and update it
    final notes = box.values.toList();
    final index = notes.indexWhere((n) => n.createdAt == note.createdAt && n.title == note.title);
    
    if (index != -1) {
      final updatedNote = FinanceNote(
        title: note.title,
        tag: newTag,
        createdAt: note.createdAt,
        amount: note.amount,
        reminderDate: null, // Remove reminder
      );

      await box.putAt(index, updatedNote);
      
      setState(() {
        note = updatedNote;
      });
      
      widget.onNoteUpdated?.call();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reminder converted to $newTag'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  /// Delete the current note
  void _deleteNote() async {
    final box = Hive.box<FinanceNote>('finance_notes');
    
    // Find the note in the box
    final notes = box.values.toList();
    final index = notes.indexWhere((n) => n.createdAt == note.createdAt && n.title == note.title);
    
    if (index != -1) {
      // Show confirmation dialog
      final shouldDelete = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Note'),
          content: const Text('Are you sure you want to delete this note? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (shouldDelete == true) {
        await box.deleteAt(index);
        
        if (mounted) {
          Navigator.pop(context); // Go back to home screen
          widget.onNoteUpdated?.call();
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Note deleted successfully'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Delete expired reminder (without converting)
  void _deleteExpiredReminder() async {
    final box = Hive.box<FinanceNote>('finance_notes');
    
    // Find the note in the box
    final notes = box.values.toList();
    final index = notes.indexWhere((n) => n.createdAt == note.createdAt && n.title == note.title);
    
    if (index != -1) {
      // Show confirmation dialog
      final shouldDelete = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Expired Reminder'),
          content: const Text('Are you sure you want to delete this expired reminder?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (shouldDelete == true) {
        await box.deleteAt(index);
        
        if (mounted) {
          Navigator.pop(context); // Go back to home screen
          widget.onNoteUpdated?.call();
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Expired reminder deleted'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Note Details'),
        centerTitle: true,
        actions: [
          // Always show delete option for all notes
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _deleteNote,
            tooltip: 'Delete Note',
          ),
          // Show convert options for expired reminders
          if (isReminderExpired)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'income') {
                  _convertReminder('Income');
                } else if (value == 'expense') {
                  _convertReminder('Expense');
                } else if (value == 'delete') {
                  _deleteExpiredReminder();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'income',
                  child: Row(
                    children: [
                      Icon(Icons.arrow_upward, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Convert to Income'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'expense',
                  child: Row(
                    children: [
                      Icon(Icons.arrow_downward, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Convert to Expense'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Reminder'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tag badge with icon
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: FinanceNote.getTagColor(note.tag),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: FinanceNote.getTagColor(note.tag).withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: FinanceNote.getTagIcon(note.tag),
              ),
            ),
            const SizedBox(height: 20),

            // Tag label
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: FinanceNote.getTagColor(note.tag).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: FinanceNote.getTagColor(note.tag),
                    width: 2,
                  ),
                ),
                child: Text(
                  note.tag,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: FinanceNote.getTagColor(note.tag),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Expired Reminder Banner
            if (isReminderExpired) ...[
              Card(
                elevation: 0,
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber, color: Colors.orange.shade700),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Reminder Expired',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'This reminder was due on ${DateFormat('MMM dd, yyyy • hh:mm a').format(note.reminderDate!)}',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _convertReminder('Income'),
                              icon: const Icon(Icons.arrow_upward),
                              label: const Text('Income'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.green,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _convertReminder('Expense'),
                              icon: const Icon(Icons.arrow_downward),
                              label: const Text('Expense'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                            ),
                          ),
                     
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Or delete this reminder without converting',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if(isReminderExpired)... [
             // Delete button for all notes (at the bottom)
            Card(
              color: Colors.red.shade50,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Delete this note permanently',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _deleteNote,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete Note'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red.shade400),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
],
            // Note title card
            Card(
              elevation: 0,
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.description,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Note Title',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      note.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Amount card (if available)
            if (note.amount != null) ...[
              Card(
                elevation: 0,
                color: FinanceNote.getTagColor(note.tag).withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.attach_money,
                            color: FinanceNote.getTagColor(note.tag),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Amount',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: FinanceNote.getTagColor(note.tag),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        note.getFormattedAmount(),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: FinanceNote.getTagColor(note.tag),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Reminder date card (if available and not expired)
            if (note.reminderDate != null && !isReminderExpired) ...[
              Card(
                elevation: 0,
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.alarm,
                            color: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Reminder Set For',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        DateFormat('EEEE, MMMM dd, yyyy').format(note.reminderDate!),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat('hh:mm a').format(note.reminderDate!),
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Date/time card
            Card(
              elevation: 0,
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Created On',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      DateFormat('EEEE, MMMM dd, yyyy').format(note.createdAt),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('hh:mm a').format(note.createdAt),
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),

            if(!isReminderExpired)...[
              // Delete button for all notes (at the bottom)
            Card(
              color: Colors.red.shade50,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Delete this note permanently',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _deleteNote,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete Note'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red.shade400),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ],
            // Info card
            Card(
              color: Colors.blue.shade50,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Swipe left on the home screen to delete this note',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}