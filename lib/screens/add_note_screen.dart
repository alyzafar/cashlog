import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/finance_note.dart';
import '../services/notification_service.dart';

/// Screen for adding a new finance note
/// Validates input and returns FinanceNote object
class AddNoteScreen extends StatefulWidget {
  const AddNoteScreen({super.key});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  String? _selectedTag;
  DateTime? _reminderDate;
  TimeOfDay? _reminderTime;
  DateTime? _transactionDate;

  final List<String> _tags = ['Income', 'Expense', 'Reminder'];

  @override
  void initState() {
    super.initState();
    _transactionDate = DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  /// Pick transaction date for Income/Expense
  Future<void> _pickTransactionDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _transactionDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(), // Only allow past dates and today
    );

    if (date != null) {
      setState(() {
        _transactionDate = date;
      });
    }
  }

  /// Pick reminder date
  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        _reminderDate = date;
      });
    }
  }

  /// Pick reminder time
  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time != null) {
      setState(() {
        _reminderTime = time;
      });
    }
  }

  /// Validates and saves the note
  void _saveNote() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Check if tag is selected
    if (_selectedTag == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a tag'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validate reminder date/time for Reminder tag
    if (_selectedTag == 'Reminder') {
      if (_reminderDate == null || _reminderTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please set reminder date and time'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    // Parse amount
    double? amount;
    if (_amountController.text.trim().isNotEmpty) {
      amount = double.tryParse(_amountController.text.trim());
      if (amount == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid amount format'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    // Combine date and time for reminder
    DateTime? finalReminderDate;
    bool reminderScheduled = false;
    String? reminderMessage;

    if (_selectedTag == 'Reminder' && _reminderDate != null && _reminderTime != null) {
      finalReminderDate = DateTime(
        _reminderDate!.year,
        _reminderDate!.month,
        _reminderDate!.day,
        _reminderTime!.hour,
        _reminderTime!.minute,
      );

      // Schedule notification
      try {
        final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        await NotificationService().scheduleReminder(
          id: notificationId,
          title: '💰 CashLog Reminder',
          body: _titleController.text.trim() +
              (amount != null ? ' - \$${amount.toStringAsFixed(2)}' : ''),
          scheduledDate: finalReminderDate,
          amount: amount,
        );

        reminderScheduled = true;
        reminderMessage = 'Reminder scheduled for ${DateFormat('MMM dd, yyyy • hh:mm a').format(finalReminderDate)}';
        
      } catch (e) {
        reminderScheduled = false;
        if (e.toString().contains('exact_alarms_not_permitted') || 
            e.toString().contains('approximately')) {
          reminderMessage = 'Reminder scheduled approximately (exact timing requires permission)';
        } else {
          reminderMessage = 'Failed to schedule reminder: $e';
        }
      }

      // Show reminder status message
      if (mounted && reminderMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(reminderMessage),
            backgroundColor: reminderScheduled ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }

    // Create new note
    final newNote = FinanceNote(
      title: _titleController.text.trim(),
      tag: _selectedTag!,
      createdAt: _transactionDate ?? DateTime.now(),
      amount: amount,
      reminderDate: finalReminderDate,
    );

    // Return note to previous screen
    if (mounted) {
      Navigator.pop(context, newNote);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Note'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Illustration icon
              Icon(
                Icons.edit_note,
                size: 80,
                color: Theme.of(context).primaryColor.withOpacity(0.3),
              ),
              const SizedBox(height: 30),

              // Title input field
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Note Title',
                  hintText: 'e.g., Salary received, Grocery shopping',
                  prefixIcon: const Icon(Icons.title),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  if (value.trim().length < 3) {
                    return 'Title must be at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Amount input field
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount (Optional)',
                  hintText: 'e.g., 1500.00',
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
              ),
              const SizedBox(height: 25),

              // Transaction date picker (for Income and Expense only)
              if (_selectedTag == 'Income' || _selectedTag == 'Expense') ...[
                const Text(
                  'Transaction Date',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today, color: Colors.blue.shade700),
                            const SizedBox(width: 10),
                            const Text(
                              'When did this happen?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        OutlinedButton.icon(
                          onPressed: _pickTransactionDate,
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _transactionDate == null
                                ? 'Select Date'
                                : DateFormat('MMM dd, yyyy').format(_transactionDate!),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You can select today or any past date',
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
                const SizedBox(height: 20),
              ],

              // Tag selector section
              const Text(
                'Select Tag',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Choice chips for tag selection
              Wrap(
                spacing: 10,
                children: _tags.map((tag) {
                  final isSelected = _selectedTag == tag;
                  return ChoiceChip(
                    label: Text(tag),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedTag = selected ? tag : null;
                        // Reset reminder when switching tags
                        if (_selectedTag != 'Reminder') {
                          _reminderDate = null;
                          _reminderTime = null;
                        }
                        // Reset transaction date when switching to Reminder
                        if (_selectedTag == 'Reminder') {
                          _transactionDate = DateTime.now();
                        }
                      });
                    },
                    selectedColor: FinanceNote.getTagColor(tag),
                    backgroundColor: Colors.grey.shade200,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    avatar: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  );
                }).toList(),
              ),
              const SizedBox(height: 25),

              // Reminder date/time picker (only for Reminder tag)
              if (_selectedTag == 'Reminder') ...[
                Card(
                  elevation: 0,
                  color: Colors.amber.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.alarm, color: Colors.amber.shade700),
                            const SizedBox(width: 10),
                            Text(
                              'Set Reminder',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),

                        // Date picker button
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _reminderDate == null
                                ? 'Select Date'
                                : DateFormat('MMM dd, yyyy').format(_reminderDate!),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Time picker button
                        OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.access_time),
                          label: Text(
                            _reminderTime == null
                                ? 'Select Time'
                                : _reminderTime!.format(context),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Set a future date and time for your reminder',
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
                const SizedBox(height: 15),
              ],

              const SizedBox(height: 25),

              // Save button
              ElevatedButton.icon(
                onPressed: _saveNote,
                icon: const Icon(Icons.save),
                label: const Text(
                  'Save Note',
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}