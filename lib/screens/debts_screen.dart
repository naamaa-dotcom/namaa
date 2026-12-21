import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/local_database.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});
  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  List<Map<String, Object?>> debts = [];
  bool loading = true;
  String filter = 'all';

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT d.id, d.party_name, d.party_type, d.amount, d.direction, d.note, d.created_at,
        COALESCE((SELECT SUM(p.amount) FROM debt_payments p WHERE p.debt_id = d.id), 0) AS paid_amount
      FROM debts d ORDER BY d.created_at DESC
    ''');
    if (!mounted) return;
    setState(() {
      debts = rows.where((r) => (r['amount'] as num) - (r['paid_amount'] as num) > 0).toList();
      loading = false;
    });
  }

  int get totalReceivable => debts.where((d) => d['direction'] == 'receivable')
      .fold(0, (s, d) => s + ((d['amount'] as num) - (d['paid_amount'] as num)).round());
  int get totalPayable => debts.where((d) => d['direction'] == 'payable')
      .fold(0, (s, d) => s + ((d['amount'] as num) - (d['paid_amount'] as num)).round());

  Future<void> recordPayment(Map<String, Object?> debt) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final remaining = ((debt['amount'] as num) - (debt['paid_amount'] as num)).round();
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(debt['direction'] == 'receivable' ? 'تحصيل من العميل' : 'سداد للمورد'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(alignment: AlignmentDirectional.centerStart, child: Text('المتبقي: $remaining ج.س')),
          const SizedBox(height: 12),
          TextField(controller: amountController, autofocus: true, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'مبلغ السداد')),
          const SizedBox(height: 8),
          TextField(controller: noteController, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            final amount = int.tryParse(amountController.text) ?? 0;
            if (amount <= 0 || amount > remaining) {
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(content: Text('أدخل مبلغاً أكبر من صفر ولا يتجاوز المتبقي')));
              return;
            }
            Navigator.pop(dialogContext, amount);
          }, child: const Text('تأكيد السداد')),
        ],
      ),
    );
    if (value == null) {
      amountController.dispose(); noteController.dispose(); return;
    }
    final db = await LocalDatabase.instance.database;
    await db.insert('debt_payments', {
      'id': const Uuid().v4(), 'debt_id': debt['id'], 'amount': value,
      'note': noteController.text.trim(), 'created_at': DateTime.now().toIso8601String(),
    });
    amountController.dispose(); noteController.dispose();
    await load();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم تسجيل السداد وتحديث الرصيد المتبقي')));
  }

  @override
  Widget build(BuildContext context) {
    final shown = debts.where((d) => filter == 'all' ||
      (filter == 'receivable' && d['direction'] == 'receivable') ||
      (filter == 'payable' && d['direction'] == 'payable')).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('الديون والتحصيل')),
      body: loading ? const Center(child: CircularProgressIndicator()) :
      RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: _summary('لنا عند العملاء', totalReceivable, Icons.call_received)),
          const SizedBox(width: 10),
          Expanded(child: _summary('علينا للموردين', totalPayable, Icons.call_made)),
        ]),
        const SizedBox(height: 16),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'all', label: Text('الكل')),
            ButtonSegment(value: 'receivable', label: Text('لنا')),
            ButtonSegment(value: 'payable', label: Text('علينا')),
          ],
          selected: {filter}, onSelectionChanged: (v) => setState(() => filter = v.first),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty) const Padding(padding: EdgeInsets.all(24),
          child: Center(child: Text('لا توجد أرصدة مستحقة في هذا التصنيف.'))),
        ...shown.map((d) {
          final original = (d['amount'] as num).round();
          final paid = (d['paid_amount'] as num).round();
          final remaining = original - paid;
          final receivable = d['direction'] == 'receivable';
          return Card(child: Padding(padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(d['party_name'] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                Chip(label: Text(receivable ? 'مستحق لنا' : 'مستحق علينا')),
              ]),
              Text('${receivable ? 'عميل' : 'مورد'} • ${(d['created_at'] as String).split('T').first}'),
              if ((d['note'] as String? ?? '').isNotEmpty) Text(d['note'] as String),
              const SizedBox(height: 10),
              _line('أصل الدين', original), _line('المسدّد', paid),
              const Divider(), _line('المتبقي', remaining, emphasize: true),
              const SizedBox(height: 10),
              Align(alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonalIcon(onPressed: () => recordPayment(d),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(receivable ? 'تسجيل تحصيل' : 'تسجيل سداد'))),
            ])));
        }),
      ])),
    );
  }

  Widget _summary(String title, int amount, IconData icon) => Card(
    child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: const Color(0xFFD6AF55)), const SizedBox(height: 8),
        Text(title, style: const TextStyle(fontSize: 12)), const SizedBox(height: 4),
        Text('$amount ج.س', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD6AF55))),
      ])),
  );

  Widget _line(String label, int amount, {bool emphasize = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontWeight: emphasize ? FontWeight.bold : FontWeight.normal)),
      Text('$amount ج.س', style: TextStyle(fontWeight: FontWeight.bold,
        color: emphasize ? const Color(0xFFD6AF55) : null)),
    ]),
  );
}
