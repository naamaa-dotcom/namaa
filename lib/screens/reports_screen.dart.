import 'package:flutter/material.dart';
import '../data/financial_reports.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String period = 'month';
  bool loading = true;
  Map<String, int> data = {};

  @override
  void initState() { super.initState(); load(); }

  DateTime? get _from {
    final now = DateTime.now();
    switch (period) {
      case 'today': return DateTime(now.year, now.month, now.day);
      case 'week': return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
      case 'month': return DateTime(now.year, now.month, 1);
      case 'year': return DateTime(now.year, 1, 1);
      default: return null;
    }
  }

  Future<void> load() async {
    setState(() => loading = true);
    final result = await FinancialReports.instance.load(from: _from);
    if (!mounted) return;
    setState(() { data = result; loading = false; });
  }

  int v(String key) => data[key] ?? 0;
  String money(String key) => '${v(key)} ج.س';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('التقارير المالية'), actions: [
      IconButton(tooltip: 'تحديث', onPressed: load, icon: const Icon(Icons.refresh)),
    ]),
    body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        DropdownButtonFormField<String>(
          value: period,
          decoration: const InputDecoration(labelText: 'الفترة الزمنية', border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'today', child: Text('اليوم')),
            DropdownMenuItem(value: 'week', child: Text('آخر 7 أيام')),
            DropdownMenuItem(value: 'month', child: Text('هذا الشهر')),
            DropdownMenuItem(value: 'year', child: Text('هذه السنة')),
            DropdownMenuItem(value: 'all', child: Text('كل الفترات')),
          ],
          onChanged: (value) { if (value == null) return; setState(() => period = value); load(); },
        ),
        const SizedBox(height: 16),
        _section('الأداء المالي'),
        _metric('إجمالي المبيعات', money('sales'), Icons.point_of_sale_outlined),
        _metric('تكلفة البضاعة المباعة', money('cogs'), Icons.inventory_outlined),
        _metric('مجمل الربح', money('gross_profit'), Icons.trending_up),
        _metric('المصروفات التشغيلية', money('expenses'), Icons.receipt_long_outlined),
        _metric('صافي الربح', money('net_profit'), Icons.account_balance_wallet_outlined, highlight: true),
        if (v('missing_cost_lines') > 0)
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, color: Colors.orange), const SizedBox(width: 8),
            Expanded(child: Text('تنبيه: توجد ${v('missing_cost_lines')} تفاصيل بيع قديمة لا تحتوي على تكلفة شراء محفوظة. لم يتم تخمين تكلفتها؛ لذلك قد يكون الربح الظاهر أعلى من الربح الفعلي لهذه الفواتير.')),
          ]))),
        const SizedBox(height: 12),
        _section('تفصيل المبيعات والمشتريات'),
        _metric('مبيعات نقدية', money('cash_sales'), Icons.payments_outlined),
        _metric('مبيعات آجلة', money('credit_sales'), Icons.credit_card_outlined),
        _metric('إجمالي المشتريات', money('purchases'), Icons.shopping_cart_outlined),
        const SizedBox(height: 12),
        _section('المخزون والديون'),
        _metric('قيمة المخزون بآخر تكلفة شراء', money('inventory_value'), Icons.warehouse_outlined),
        _metric('الكمية الحالية بالمخزون', '${v('inventory_units')}', Icons.inventory_2_outlined),
        _metric('مستحقات العملاء لنا', money('receivable'), Icons.call_received),
        _metric('مستحقات الموردين علينا', money('payable'), Icons.call_made),
        const SizedBox(height: 12),
        _section('حركة النقدية خلال الفترة'),
        _metric('مبيعات محصلة وتحصيلات ديون', money('cash_in'), Icons.south_west),
        _metric('مدفوعات مشتريات وسداد ديون ومصروفات', money('cash_out'), Icons.north_east),
        _metric('صافي حركة النقدية', money('net_cash_flow'), Icons.account_balance, highlight: true),
        const Padding(padding: EdgeInsets.only(top: 14), child: Text(
          'ملاحظة محاسبية: المشتريات تُضاف للمخزون ولا تُخصم مباشرة من الربح. تُحمّل تكلفة الصنف عند بيعه. تحصيل الدين أو سداد المورد حركة نقدية ولا يُسجّل مبيعاً أو مصروفاً جديداً. تُعامل المصروفات المسجلة حالياً كمصروفات مدفوعة عند تسجيلها.',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        )),
      ]),
    ),
  );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFD6AF55))),
  );

  Widget _metric(String title, String value, IconData icon, {bool highlight = false}) => Card(
    child: ListTile(
      leading: Icon(icon, color: highlight ? const Color(0xFFD6AF55) : null),
      title: Text(title),
      trailing: Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,
        color: highlight ? const Color(0xFFD6AF55) : null)),
    ),
  );
}
