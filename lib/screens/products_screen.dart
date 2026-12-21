import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/local_database.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}
class _ProductsScreenState extends State<ProductsScreen> {
  List<Map<String,Object?>> rows = [];
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    final db = await LocalDatabase.instance.database;
    final result = await db.query('products', orderBy: 'name');
    if (mounted) setState(() => rows = result);
  }
  Future<void> addProduct() async {
    final name = TextEditingController(), price = TextEditingController(), qty = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('إضافة منتج'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المنتج')),
        TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'سعر البيع بالجنيه')),
        TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ'))],
    ));
    final parsedPrice = int.tryParse(price.text) ?? 0;
    final parsedQty = double.tryParse(qty.text) ?? 0;
    if (ok != true || name.text.trim().isEmpty || parsedPrice <= 0 || parsedQty < 0) return;
    final db = await LocalDatabase.instance.database;
    await db.insert('products', {'id': const Uuid().v4(), 'name': name.text.trim(), 'selling_price': parsedPrice, 'quantity': parsedQty, 'updated_at': DateTime.now().toIso8601String()});
    await load();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المنتجات')),
    floatingActionButton: FloatingActionButton.extended(onPressed: addProduct, label: const Text('إضافة منتج'), icon: const Icon(Icons.add)),
    body: rows.isEmpty ? const Center(child: Text('لا توجد منتجات. أضف أول منتج.')) : ListView.builder(
      padding: const EdgeInsets.all(12), itemCount: rows.length,
      itemBuilder: (context, i) { final r = rows[i]; return Card(child: ListTile(
        title: Text(r['name'] as String),
        subtitle: Text('الكمية: ${r['quantity']}'),
        trailing: Text('${r['selling_price']} ج.س', style: const TextStyle(color: Color(0xFFD6AF55), fontWeight: FontWeight.bold)),
      )); },
    ),
  );
}
