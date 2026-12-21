import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/local_database.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}
class _ExpensesScreenState extends State<ExpensesScreen> {
  final category = TextEditingController(); final amount = TextEditingController(); final note = TextEditingController();
  List<Map<String,Object?>> rows = [];
  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { category.dispose(); amount.dispose(); note.dispose(); super.dispose(); }
  Future<void> load() async { final db = await LocalDatabase.instance.database; final r = await db.query('expenses', orderBy: 'created_at DESC'); if (mounted) setState(() => rows = r); }
  Future<void> add() async {
    final a = int.tryParse(amount.text) ?? 0;
    if (category.text.trim().isEmpty || a <= 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل بند المصروف ومبلغاً صحيحاً'))); return; }
    final db = await LocalDatabase.instance.database;
    await db.insert('expenses', {'id': const Uuid().v4(), 'category': category.text.trim(), 'amount': a, 'note': note.text.trim(), 'created_at': DateTime.now().toIso8601String()});
    category.clear(); amount.clear(); note.clear(); await load();
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('المصروفات')), body: ListView(padding: const EdgeInsets.all(16), children: [
    TextField(controller: category, decoration: const InputDecoration(labelText: 'بند المصروف (إيجار، كهرباء، نقل...)')),
    const SizedBox(height: 10), TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ بالجنيه السوداني')),
    const SizedBox(height: 10), TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
    const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: add, icon: const Icon(Icons.save_outlined), label: const Text('حفظ المصروف'))),
    const SizedBox(height: 20), const Text('سجل المصروفات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    if (rows.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد مصروفات مسجلة.')),
    ...rows.map((r) => Card(child: ListTile(title: Text(r['category'] as String), subtitle: Text('${(r['created_at'] as String).substring(0,10)}  ${r['note'] ?? ''}'), trailing: Text('${r['amount']} ج.س', style: const TextStyle(color: Color(0xFFD6AF55), fontWeight: FontWeight.bold))))),
  ]));
}
