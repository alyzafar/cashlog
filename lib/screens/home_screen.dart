import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/finance_note.dart';
import 'add_note_screen.dart';
import 'note_details_screen.dart';
import 'about_screen.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Box<FinanceNote> notesBox;
  String _summaryFilter = '7 days';
  String _notesFilter = '7 days';
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    notesBox = Hive.box<FinanceNote>('finance_notes');
  }

  /// Get filtered notes based on current filter
  List<FinanceNote> getFilteredNotes() {
    final allNotes = notesBox.values.toList().reversed.toList();
    final now = DateTime.now();
    DateTime startDate;

    switch (_notesFilter) {
      case '7 days':
        startDate = now.subtract(const Duration(days: 7));
        break;
      case '30 days':
        startDate = now.subtract(const Duration(days: 30));
        break;
      case 'custom':
        if (_customStartDate != null && _customEndDate != null) {
          return allNotes.where((note) {
            return note.createdAt.isAfter(_customStartDate!) &&
                note.createdAt.isBefore(_customEndDate!.add(const Duration(days: 1)));
          }).toList();
        }
        return allNotes;
      default:
        startDate = now.subtract(const Duration(days: 7));
    }

    return allNotes.where((note) => note.createdAt.isAfter(startDate)).toList();
  }

  /// Get summary data based on current filter
  Map<String, double> getSummaryData() {
    final allNotes = notesBox.values.toList();
    final now = DateTime.now();
    DateTime startDate;

    switch (_summaryFilter) {
      case '7 days':
        startDate = now.subtract(const Duration(days: 7));
        break;
      case '30 days':
        startDate = now.subtract(const Duration(days: 30));
        break;
      case 'custom':
        if (_customStartDate != null && _customEndDate != null) {
          final filteredNotes = allNotes.where((note) {
            return note.createdAt.isAfter(_customStartDate!) &&
                note.createdAt.isBefore(_customEndDate!.add(const Duration(days: 1)));
          }).toList();
          return _calculateTotals(filteredNotes);
        }
        return _calculateTotals(allNotes);
      default:
        startDate = now.subtract(const Duration(days: 7));
    }

    final filteredNotes = allNotes.where((note) => note.createdAt.isAfter(startDate)).toList();
    return _calculateTotals(filteredNotes);
  }

  Map<String, double> _calculateTotals(List<FinanceNote> notes) {
    double income = 0;
    double expenses = 0;

    for (final note in notes) {
      if (note.tag == 'Income' && note.amount != null) {
        income += note.amount!;
      } else if (note.tag == 'Expense' && note.amount != null) {
        expenses += note.amount!;
      }
    }

    return {
      'income': income,
      'expenses': expenses,
      'balance': income - expenses,
    };
  }

  /// Pick custom date range
  Future<void> _pickCustomDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      currentDate: DateTime.now(),
      saveText: 'Apply',
    );

    if (picked != null) {
      setState(() {
        _customStartDate = picked.start;
        _customEndDate = picked.end;
        _summaryFilter = 'custom';
        _notesFilter = 'custom';
      });
    }
  }

  /// Convert reminder to income/expense
  void _convertReminder(FinanceNote note, String newTag, int index) async {
    final updatedNote = FinanceNote(
      title: note.title,
      tag: newTag,
      createdAt: note.createdAt,
      amount: note.amount,
      reminderDate: null, // Remove reminder
    );

    await notesBox.putAt(index, updatedNote);
    setState(() {});
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reminder converted to $newTag'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  /// Delete expired reminder
  void _deleteExpiredReminder(int index) async {
    await notesBox.deleteAt(index);
    setState(() {});
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expired reminder deleted'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Check if reminder is expired
  bool isReminderExpired(FinanceNote note) {
    return note.tag == 'Reminder' && 
           note.reminderDate != null && 
           note.reminderDate!.isBefore(DateTime.now());
  }

  /// Adds a new note and saves to Hive
  void _addNote() async {
    final newNote = await Navigator.push<FinanceNote>(
      context,
      MaterialPageRoute(builder: (context) => const AddNoteScreen()),
    );

    if (newNote != null) {
      await notesBox.add(newNote);
      setState(() {});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Note added successfully!'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

 /// Deletes a note from Hive
void _deleteNote(int index) async {
  // Store the note for potential undo
  final deletedNote = notesBox.getAt(index);
  
  await notesBox.deleteAt(index);
  setState(() {});

  if (mounted) {
    // Create a scaffold messenger state to control the snackbar
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    // Show the snackbar with undo option
    final snackBar = SnackBar(
      content: const Text('Note deleted'),
      duration: const Duration(seconds: 5),
      backgroundColor: Colors.red,
      action: SnackBarAction(
        label: 'UNDO',
        textColor: Colors.white,
        onPressed: () async {
          // Re-add the deleted note
          await notesBox.add(deletedNote!);
          setState(() {});
          
          // Show a confirmation that undo was successful
          scaffoldMessenger.showSnackBar(
            const SnackBar(
              content: Text('Note restored'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        },
      ),
    );
    
    scaffoldMessenger.showSnackBar(snackBar);
    
    // Optional: If you want to automatically hide the snackbar after 5 seconds even with action
    // This is the default behavior, but we're being explicit
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && scaffoldMessenger.mounted) {
        scaffoldMessenger.hideCurrentSnackBar();
      }
    });
  }
}

  void _viewNote(FinanceNote note) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NoteDetailsScreen(
          note: note,
          onNoteUpdated: () => setState(() {}),
        ),
      ),
    );
  }

  /// Refresh data
  Future<void> _refreshData() async {
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    final summaryData = getSummaryData();
    final filteredNotes = getFilteredNotes();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'CashLog – Finance Wallet',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'about') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AboutScreen()),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'about',
                child: Row(
                  children: [
                    Icon(Icons.info_outline),
                    SizedBox(width: 10),
                    Text('About App'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: Column(
          children: [
            // Summary Cards Section
            _buildSummaryCards(summaryData),
            
            // Notes List Section
            Expanded(
              child: filteredNotes.isEmpty ? _buildEmptyState() : _buildNotesList(filteredNotes),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNote,
        icon: const Icon(Icons.add),
        label: const Text('Add Note'),
        elevation: 4,
      ),
    );
  }

  Widget _buildSummaryCards(Map<String, double> data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade800,
            Colors.purple.shade700,
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Filter Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Financial Summary',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _summaryFilter,
                    icon: const Icon(Icons.filter_list, color: Colors.white, size: 16),
                    dropdownColor: Colors.blue.shade800,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    onChanged: (String? newValue) {
                      if (newValue == 'custom') {
                        _pickCustomDateRange();
                      } else {
                        setState(() {
                          _summaryFilter = newValue!;
                        });
                      }
                    },
                    items: ['7 days', '30 days', 'custom'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Summary Cards
          Row(
            children: [
              // Income Card
              Expanded(
                child: _buildSummaryCard(
                  'Income',
                  data['income']!,
                  Colors.green.shade400,
                  Icons.arrow_upward,
                ),
              ),
              const SizedBox(width: 12),
              // Expenses Card
              Expanded(
                child: _buildSummaryCard(
                  'Expenses',
                  data['expenses']!,
                  Colors.red.shade400,
                  Icons.arrow_downward,
                ),
              ),
              const SizedBox(width: 12),
              // Balance Card
              Expanded(
                child: _buildSummaryCard(
                  'Balance',
                  data['balance']!,
                  data['balance']! >= 0 ? Colors.green.shade400 : Colors.red.shade400,
                  data['balance']! >= 0 ? Icons.trending_up : Icons.trending_down,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, double amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_balance_wallet,
            size: 120,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 20),
          Text(
            'No notes found',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Try changing the filter or add a new note',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesList(List<FinanceNote> notes) {
    return Column(
      children: [
        // Notes Filter Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Notes (${notes.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _notesFilter,
                    icon: const Icon(Icons.filter_list, size: 16),
                    style: const TextStyle(fontSize: 12, color: Colors.black),
                    onChanged: (String? newValue) {
                      if (newValue == 'custom') {
                        _pickCustomDateRange();
                      } else {
                        setState(() {
                          _notesFilter = newValue!;
                        });
                      }
                    },
                    items: ['7 days', '30 days', 'custom'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(
                          value,
                          style: const TextStyle(color: Colors.black),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              final originalIndex = notesBox.values.toList().indexOf(note);
              
              return Dismissible(
                key: Key('${note.createdAt}_${note.title}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.delete,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                confirmDismiss: (direction) async {
                  return await showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Note'),
                      content: const Text('Are you sure you want to delete this note?'),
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
                },
                onDismissed: (direction) => _deleteNote(originalIndex),
                child: _buildNoteCard(note, originalIndex),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNoteCard(FinanceNote note, int hiveIndex) {
    final isExpiredReminder = isReminderExpired(note);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _viewNote(note),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: FinanceNote.getTagColor(note.tag),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: FinanceNote.getTagIcon(note.tag),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        if (note.amount != null) ...[
                          Text(
                            note.getFormattedAmount(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: FinanceNote.getTagColor(note.tag),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: FinanceNote.getTagColor(note.tag).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: FinanceNote.getTagColor(note.tag),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                note.tag,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: FinanceNote.getTagColor(note.tag),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                DateFormat('MMM dd, yyyy • hh:mm a').format(note.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
              // Expired Reminder Actions
              if (isExpiredReminder) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  '⏰ Reminder expired on ${DateFormat('MMM dd, yyyy').format(note.reminderDate!)}',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: OutlinedButton.icon(
                          onPressed: () => _convertReminder(note, 'Income', hiveIndex),
                          icon: const Icon(Icons.arrow_upward, size: 14),
                          label: const Text(
                            'To Income',
                            style: TextStyle(fontSize: 11),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.green,
                            side: BorderSide(color: Colors.green.shade400),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: OutlinedButton.icon(
                          onPressed: () => _convertReminder(note, 'Expense', hiveIndex),
                          icon: const Icon(Icons.arrow_downward, size: 14),
                          label: const Text(
                            'To Expense',
                            style: TextStyle(fontSize: 11),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: BorderSide(color: Colors.red.shade400),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 36,
                      child: IconButton(
                        onPressed: () => _deleteExpiredReminder(hiveIndex),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        color: Colors.red,
                        tooltip: 'Delete Reminder',
                      ),
                    ),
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