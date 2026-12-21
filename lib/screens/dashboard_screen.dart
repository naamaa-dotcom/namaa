import 'package:flutter/material.dart';
import '../data/financial_reports.dart';
import '../data/local_database.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, int> report = {};
  int products = 0;
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final values = await FinancialReports.instance.load();
    final db = await LocalDatabase.instance.database;
    final p = await db.rawQuery('SELECT COUNT(*) AS count FROM products');
    if (!mounted) return;
    setState(() {
      report = values;
      products = (p.first['count'] as num).toInt();
      loading = false;
    });
  }

  String money(String key) => '${report[key] ?? 0} ج.س';

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: load,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('نماء', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFFD6AF55))),
      const Text('إدارة أذكى. تجارة أنجح.'),
      const SizedBox(height: 20),
      if (loading) const LinearProgressIndicator(),
      Wrap(spacing: 12, runSpacing: 12, children: [
        _Metric(title: 'المبيعات', value: money('sales'), icon: Icons.trending_up),
        _Metric(title: 'تكلفة البضاعة', value: money('cogs'), icon: Icons.inventory_2_outlined),
        _Metric(title: 'مجمل الربح', value: money('gross_profit'), icon: Icons.show_chart),
        _Metric(title: 'المصروفات', value: money('expenses'), icon: Icons.payments_outlined),
        _Metric(title: 'صافي الربح', value: money('net_profit'), icon: Icons.account_balance_wallet_outlined),
        _Metric(title: 'المنتجات', value: '$products', icon: Icons.inventory),
      ]),
      const SizedBox(height: 20),
      Card(child: ListTile(leading: const Icon(Icons.wifi_off, color: Color(0xFFD6AF55)), title: const Text('وضع العمل دون إنترنت'), subtitle: const Text('يتم حفظ العمليات على هذا الجهاز.'))),
      if ((report['missing_cost_lines'] ?? 0) > 0)
        const Padding(padding: EdgeInsets.only(top: 12), child: Text('بعض فواتير البيع القديمة لا تحتوي على تكلفة شراء محفوظة؛ راجع تنبيه التقارير قبل الاعتماد على صافي الربح.', style: TextStyle(color: Colors.orange))),
      const Padding(padding: EdgeInsets.only(top: 12), child: Text('الأرباح محسوبة بعد تكلفة البضاعة المباعة والمصروفات التشغيلية.')),
    ]),
  );
}

class _Metric extends StatelessWidget {
  final String title, value;
  final IconData icon;
  const _Metric({required this.title, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(width: 155, child: Card(child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFD6AF55)), const SizedBox(height: 10),
      Text(title, style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 5), Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    ]),
  )));
}
