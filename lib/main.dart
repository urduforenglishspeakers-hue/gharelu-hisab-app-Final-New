import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const GhareluHisabApp());
}

class GhareluHisabApp extends StatelessWidget {
  const GhareluHisabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gharelu Hisab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HisabHomePage(),
    );
  }
}

class HisabEntry {
  final String title;
  final double amount;
  final bool isIncome;
  final String dateText;

  HisabEntry({
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.dateText,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'amount': amount,
        'isIncome': isIncome,
        'dateText': dateText,
      };

  factory HisabEntry.fromJson(Map<String, dynamic> json) => HisabEntry(
        title: (json['title'] ?? '').toString(),
        amount: double.tryParse((json['amount'] ?? 0).toString()) ?? 0.0,
        isIncome: json['isIncome'] == true,
        dateText: (json['dateText'] ?? '').toString(),
      );
}

class HisabHomePage extends StatefulWidget {
  const HisabHomePage({super.key});

  @override
  State<HisabHomePage> createState() => _HisabHomePageState();
}

class _HisabHomePageState extends State<HisabHomePage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  bool _isIncome = false;
  List<HisabEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList('gharelu_hisab_entries_v1') ?? [];
    final loaded = <HisabEntry>[];
    for (final item in rawList) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map<String, dynamic>) {
          loaded.add(HisabEntry.fromJson(decoded));
        }
      } catch (_) {}
    }
    setState(() {
      _entries = loaded;
      _loading = false;
    });
  }

  Future<void> _saveEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _entries.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList('gharelu_hisab_entries_v1', encoded);
  }

  double get _totalIncome => _entries
      .where((e) => e.isIncome)
      .fold(0.0, (sum, item) => sum + item.amount);

  double get _totalExpense => _entries
      .where((e) => !e.isIncome)
      .fold(0.0, (sum, item) => sum + item.amount);

  double get _balance => _totalIncome - _totalExpense;

  String _formatNum(double value) {
    if (value % 1 == 0) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  Future<void> _addEntry() async {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('براہِ کرم درست تفصیل اور رقم درج کریں')),
      );
      return;
    }

    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final newEntry = HisabEntry(
      title: title,
      amount: amount,
      isIncome: _isIncome,
      dateText: dateStr,
    );

    setState(() {
      _entries.insert(0, newEntry);
    });
    await _saveEntries();

    _titleController.clear();
    _amountController.clear();
  }

  Future<void> _deleteEntry(int index) async {
    setState(() {
      _entries.removeAt(index);
    });
    await _saveEntries();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('گھریلو حساب (Gharelu Hisab)'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('آمدنی',
                                  style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(_formatNum(_totalIncome),
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('خرچ',
                                  style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(_formatNum(_totalExpense),
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('باقی',
                                  style: TextStyle(
                                      color: Colors.teal,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(_formatNum(_balance),
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Text('خرچ'),
                                  selected: !_isIncome,
                                  onSelected: (_) =>
                                      setState(() => _isIncome = false),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Text('آمدنی'),
                                  selected: _isIncome,
                                  onSelected: (_) =>
                                      setState(() => _isIncome = true),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _titleController,
                            decoration: const InputDecoration(
                              labelText: 'تفصیل (مثلاً دودھ، راشن، تنخواہ)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'رقم',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _addEntry,
                              icon: const Icon(Icons.add),
                              label: const Text('محفوظ کریں'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _entries.isEmpty
                      ? const Center(
                          child: Text('ابھی کوئی اندراج موجود نہیں ہے'),
                        )
                      : ListView.builder(
                          itemCount: _entries.length,
                          itemBuilder: (context, index) {
                            final item = _entries[index];
                            return ListTile(
                              leading: Icon(
                                item.isIncome
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                color: item.isIncome ? Colors.green : Colors.red,
                              ),
                              title: Text(item.title),
                              subtitle: Text(item.dateText),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _formatNum(item.amount),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: item.isIncome
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _deleteEntry(index),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
