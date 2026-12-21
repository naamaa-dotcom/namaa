import 'package:flutter/material.dart';
import 'purchases_screen.dart';
import 'expenses_screen.dart';
import 'debts_screen.dart';
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('المزيد')), body: ListView(children: [
    ListTile(leading: const Icon(Icons.shopping_bag_outlined), title: const Text('المشتريات والموردون'), subtitle: const Text('تسجيل فواتير الشراء وتحديث المخزون'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchasesScreen()))),
    ListTile(leading: const Icon(Icons.payments_outlined), title: const Text('المصروفات'), subtitle: const Text('تسجيل المصروفات التشغيلية'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen()))),
    const Divider(),
    const ListTile(leading: Icon(Icons.people_outline), title: Text('العملاء والموردون'), subtitle: Text('قيد التطوير')),
    ListTile(leading: const Icon(Icons.book_outlined), title: const Text('الديون والتحصيل'), subtitle: const Text('متابعة المستحقات وتسجيل السداد'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DebtsScreen()))),
    const ListTile(leading: Icon(Icons.cloud_sync_outlined), title: Text('النسخ الاحتياطي والمزامنة'), subtitle: Text('قيد التطوير')),
    const ListTile(leading: Icon(Icons.settings_outlined), title: Text('الإعدادات'), subtitle: Text('قيد التطوير')),
  ]));
}
