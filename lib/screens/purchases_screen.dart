import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/local_database.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});
  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  List<Map<String, Object?>> products = [], purchases = [];
  final supplier = TextEditingController();
  final paid = TextEditingController(text: '0');
  final qty = TextEditingController(text: '1');
  final cost = TextEditingController();
  String? productId;
  final List<Map<String, Object?>> cart = [];
  bool saving = false;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { supplier.dispose(); paid.dispose(); qty.dispose(); cost.dispose(); super.dispose(); }
  Future<void> load() async {
    final db = await LocalDatabase.instance.database;
    final p = await db.query('products', orderBy: 'name');
    final h = await db.query('purchases', orderBy: 'created_at DESC', limit: 30);
    if (mounted) setState(() { products = p; purchases = h; if (productId == null && p.isNotEmpty) productId = p.first['id'] as String; });
  }
  int get total => cart.fold(0, (s, x) => s + (x['line_total'] as int));
  Future<void> addLine() async {
    final q = double.tryParse(qty.text) ?? 0;
    final c = int.tryParse(cost.text) ?? 0;
    final p = products.where((x) => x['id'] == productId).firstOrNull;
    if (p == null || q <= 0 || c <= 0) { message('اختر منتجاً وأدخل كمية وتكلفة صحيحتين'); return; }
    setState(() { cart.add({'product_id': p['id'], 'product_name': p['name'], 'quantity': q, 'unit_cost': c, 'line_total': (q*c).round()}); qty.text = '1'; cost.clear(); });
  }
  Future<void> savePurchase() async {
    if (saving || cart.isEmpty) { message('أضف صنفاً واحداً على الأقل'); return; }
    final paidValue = int.tryParse(paid.text) ?? -1;
    if (paidValue < 0 || paidValue > total) { message('المبلغ المدفوع يجب أن يكون بين صفر وإجمالي الفاتورة'); return; }
    setState(() => saving = true);
    final db = await LocalDatabase.instance.database;
    final id = const Uuid().v4(); final now = DateTime.now().toIso8601String();
    try {
      await db.transaction((txn) async {
        await txn.insert('purchases', {'id': id, 'supplier_name': supplier.text.trim().isEmpty ? 'مورد غير محدد' : supplier.text.trim(), 'total': total, 'paid': paidValue, 'created_at': now});
        for (final line in cart) {
          await txn.insert('purchase_items', {'id': const Uuid().v4(), 'purchase_id': id, ...line});
          final current = await txn.query('products', columns: ['quantity'], where: 'id = ?', whereArgs: [line['product_id']], limit: 1);
          if (current.isEmpty) throw Exception('المنتج غير موجود');
          await txn.update('products', {'quantity': (current.first['quantity'] as num).toDouble() + (line['quantity'] as double), 'purchase_price': line['unit_cost'], 'updated_at': now}, where: 'id = ?', whereArgs: [line['product_id']]);
        }
        if (paidValue < total) await txn.insert('debts', {'id': const Uuid().v4(), 'party_name': supplier.text.trim().isEmpty ? 'مورد غير محدد' : supplier.text.trim(), 'party_type': 'supplier', 'amount': total-paidValue, 'direction': 'payable', 'note': 'متبقي فاتورة مشتريات', 'created_at': now});
      });
      if (!mounted) return;
      setState(() { cart.clear(); supplier.clear(); paid.text = '0'; });
      await load(); message('تم حفظ فاتورة الشراء وتحديث المخزون');
    } catch (e) { message('تعذر الحفظ: $e'); }
    finally { if (mounted) setState(() => saving = false); }
  }
  void message(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المشتريات والموردون')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      TextField(controller: supplier, decoration: const InputDecoration(labelText: 'اسم المورد')),
      const SizedBox(height: 12),
      if (products.isEmpty) const Text('أضف المنتجات أولاً من شاشة المنتجات.') else DropdownButtonFormField<String>(value: productId, decoration: const InputDecoration(labelText: 'المنتج'), items: products.map((p) => DropdownMenuItem(value: p['id'] as String, child: Text(p['name'] as String))).toList(), onChanged: (v) => setState(() => productId = v)),
      const SizedBox(height: 10),
      Row(children: [Expanded(child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية'))), const SizedBox(width: 8), Expanded(child: TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تكلفة الوحدة')))]),
      const SizedBox(height: 10), Align(alignment: AlignmentDirectional.centerStart, child: FilledButton.tonalIcon(onPressed: addLine, icon: const Icon(Icons.add), label: const Text('إضافة للصنف'))),
      const SizedBox(height: 8),
      ...cart.asMap().entries.map((e) => Card(child: ListTile(title: Text(e.value['product_name'] as String), subtitle: Text('الكمية: ${e.value['quantity']} × ${e.value['unit_cost']}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('${e.value['line_total']} ج.س'), IconButton(onPressed: () => setState(() => cart.removeAt(e.key)), icon: const Icon(Icons.delete_outline))])))),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [ _amount('الإجمالي', total), const SizedBox(height: 8), TextField(controller: paid, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ المدفوع')), const SizedBox(height: 8), _amount('المتبقي للمورد', (total-(int.tryParse(paid.text) ?? 0)).clamp(0, total).toInt()), const SizedBox(height: 10), SizedBox(width: double.infinity, child: FilledButton(onPressed: saving ? null : savePurchase, child: Text(saving ? 'جارٍ الحفظ...' : 'حفظ فاتورة الشراء')))]))),
      const SizedBox(height: 20), const Text('آخر المشتريات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      if (purchases.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد فواتير مشتريات بعد.')),
      ...purchases.map((p) => Card(child: ListTile(title: Text(p['supplier_name'] as String? ?? 'مورد'), subtitle: Text((p['created_at'] as String).substring(0, 10)), trailing: Text('${p['total']} ج.س')))),
    ]),
  );
  Widget _amount(String label, int value) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label), Text('$value ج.س', style: const TextStyle(color: Color(0xFFD6AF55), fontWeight: FontWeight.bold))]);
}
