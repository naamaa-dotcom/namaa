import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/local_database.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _CartLine {
  final String productId;
  final String name;
  final int unitPrice;
  final int unitCost;
  final double available;
  double quantity;
  _CartLine({
    required this.productId,
    required this.name,
    required this.unitPrice,
    required this.unitCost,
    required this.available,
    this.quantity = 1,
  });
  int get total => (unitPrice * quantity).round();
}

class _SalesScreenState extends State<SalesScreen> {
  final _uuid = const Uuid();
  final _customerController = TextEditingController();
  List<Map<String, Object?>> _products = [];
  final List<_CartLine> _cart = [];
  String _payment = 'cash';
  bool _loading = false;

  int get _total => _cart.fold(0, (sum, line) => sum + line.total);

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _customerController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query('products', orderBy: 'name');
    if (mounted) setState(() => _products = rows);
  }

  void _addProduct(Map<String, Object?> product) {
    final id = product['id'] as String;
    final available = (product['quantity'] as num?)?.toDouble() ?? 0;
    if (available <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الكمية غير متوفرة في المخزون')),
      );
      return;
    }
    setState(() {
      final existing = _cart.where((line) => line.productId == id);
      if (existing.isNotEmpty) {
        if (existing.first.quantity < available) {
          existing.first.quantity += 1;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لا توجد كمية إضافية كافية')),
          );
        }
      } else {
        _cart.add(_CartLine(
          productId: id,
          name: product['name'] as String,
          unitPrice: (product['selling_price'] as num).toInt(),
          unitCost: (product['purchase_price'] as num?)?.toInt() ?? 0,
          available: available,
        ));
      }
    });
  }

  Future<void> _completeSale() async {
    if (_cart.isEmpty || _loading) return;
    if (_payment == 'credit' && _customerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم العميل للبيع الآجل')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final db = await LocalDatabase.instance.database;
      final now = DateTime.now().toIso8601String();
      final saleId = _uuid.v4();
      final invoiceNo = 'NM-${DateTime.now().millisecondsSinceEpoch}';
      final customer = _customerController.text.trim();

      await db.transaction((txn) async {
        // Re-check stock inside the transaction to prevent negative inventory.
        for (final line in _cart) {
          final rows = await txn.query(
            'products',
            columns: ['quantity'],
            where: 'id = ?',
            whereArgs: [line.productId],
            limit: 1,
          );
          if (rows.isEmpty ||
              (rows.first['quantity'] as num).toDouble() < line.quantity) {
            throw StateError('المخزون تغير. راجع الكميات ثم حاول مجدداً.');
          }
        }

        await txn.insert('sales', {
          'id': saleId,
          'invoice_no': invoiceNo,
          'total': _total,
          'paid': _payment == 'cash' ? _total : 0,
          'payment_status': _payment,
          'created_at': now,
        });

        for (final line in _cart) {
          await txn.insert('sale_items', {
            'id': _uuid.v4(),
            'sale_id': saleId,
            'product_id': line.productId,
            'product_name': line.name,
            'quantity': line.quantity,
            'unit_price': line.unitPrice,
            'unit_cost': line.unitCost,
            'line_total': line.total,
          });
          await txn.rawUpdate(
            'UPDATE products SET quantity = quantity - ?, updated_at = ? WHERE id = ?',
            [line.quantity, now, line.productId],
          );
        }

        if (_payment == 'credit') {
          await txn.insert('debts', {
            'id': _uuid.v4(),
            'party_name': customer,
            'party_type': 'customer',
            'amount': _total,
            'direction': 'receivable',
            'note': 'فاتورة $invoiceNo',
            'created_at': now,
          });
        }
      });

      if (!mounted) return;
      setState(() {
        _cart.clear();
        _customerController.clear();
        _payment = 'cash';
      });
      await _loadProducts();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ الفاتورة $invoiceNo بنجاح')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ الفاتورة: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('المبيعات والفواتير'),
      actions: [
        IconButton(
          tooltip: 'تحديث المنتجات',
          onPressed: _loadProducts,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('اختر المنتجات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_products.isEmpty)
            const Card(child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('لا توجد منتجات. أضف منتجات من شاشة المنتجات أولاً.'),
            ))
          else
            ..._products.map((product) {
              final quantity = (product['quantity'] as num?)?.toDouble() ?? 0;
              return Card(
                child: ListTile(
                  title: Text(product['name'] as String),
                  subtitle: Text('المتاح: $quantity'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${product['selling_price']} ج.س',
                        style: const TextStyle(color: Color(0xFFD6AF55), fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: quantity > 0 ? () => _addProduct(product) : null,
                        icon: const Icon(Icons.add_circle_outline, color: Color(0xFFD6AF55)),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 18),
          const Text('سلة الفاتورة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (_cart.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('لم تتم إضافة منتجات إلى الفاتورة بعد.'),
            )
          else
            ..._cart.map((line) => Card(
              child: ListTile(
                title: Text(line.name),
                subtitle: Text('${line.unitPrice} ج.س × ${line.quantity}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${line.total} ج.س'),
                    IconButton(
                      tooltip: 'حذف من الفاتورة',
                      onPressed: () => setState(() => _cart.remove(line)),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            )),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('الإجمالي', style: TextStyle(fontSize: 18)),
                    Text('$_total ج.س', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFD6AF55))),
                  ]),
                  const SizedBox(height: 12),
                  const Text('طريقة الدفع'),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: 'cash',
                    groupValue: _payment,
                    onChanged: (value) => setState(() => _payment = value!),
                    title: const Text('نقداً'),
                    dense: true,
                  ),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: 'credit',
                    groupValue: _payment,
                    onChanged: (value) => setState(() => _payment = value!),
                    title: const Text('آجل – على الحساب'),
                    dense: true,
                  ),
                  if (_payment == 'credit')
                    TextField(
                      controller: _customerController,
                      decoration: const InputDecoration(labelText: 'اسم العميل'),
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _cart.isNotEmpty && !_loading ? _completeSale : null,
                    icon: _loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.receipt_long),
                    label: Text(_loading ? 'جارٍ الحفظ...' : 'حفظ الفاتورة'),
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
