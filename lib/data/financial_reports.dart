import 'package:sqflite/sqflite.dart';
import 'local_database.dart';

/// Accounting summaries calculated from the local SQLite ledger.
/// All amounts are stored as whole Sudanese pounds (SDG).
class FinancialReports {
  FinancialReports._();
  static final FinancialReports instance = FinancialReports._();

  Future<Map<String, int>> load({DateTime? from, DateTime? to}) async {
    final db = await LocalDatabase.instance.database;
    final salesFilter = _dateFilter('created_at', from, to);
    final expenseFilter = _dateFilter('created_at', from, to);
    final purchaseFilter = _dateFilter('created_at', from, to);
    final paymentFilter = _dateFilter('p.created_at', from, to);

    final sales = await _one(db, '''
      SELECT COALESCE(SUM(total),0) AS sales,
             COALESCE(SUM(paid),0) AS cash_sales,
             COALESCE(SUM(total-paid),0) AS credit_sales
      FROM sales ${salesFilter.sql}
    ''', salesFilter.args);

    final costs = await _one(db, '''
      SELECT COALESCE(SUM(si.quantity * si.unit_cost),0) AS cogs,
             COALESCE(SUM(CASE WHEN si.unit_cost = 0 THEN 1 ELSE 0 END),0) AS missing_cost_lines
      FROM sale_items si JOIN sales s ON s.id = si.sale_id
      ${salesFilter.sql.isEmpty ? '' : salesFilter.sql.replaceAll('created_at', 's.created_at')}
    ''', salesFilter.args);

    final expenses = await _one(db,
      'SELECT COALESCE(SUM(amount),0) AS total FROM expenses ${expenseFilter.sql}',
      expenseFilter.args);
    final purchases = await _one(db, '''
      SELECT COALESCE(SUM(total),0) AS total,
             COALESCE(SUM(paid),0) AS paid
      FROM purchases ${purchaseFilter.sql}
    ''', purchaseFilter.args);
    final inventory = await _one(db, '''
      SELECT COALESCE(SUM(quantity * purchase_price),0) AS value,
             COALESCE(SUM(quantity),0) AS units
      FROM products
    ''', const []);
    final debts = await _one(db, '''
      SELECT
        COALESCE(SUM(CASE WHEN d.direction='receivable' THEN
          d.amount - COALESCE((SELECT SUM(dp.amount) FROM debt_payments dp WHERE dp.debt_id=d.id),0)
        ELSE 0 END),0) AS receivable,
        COALESCE(SUM(CASE WHEN d.direction='payable' THEN
          d.amount - COALESCE((SELECT SUM(dp.amount) FROM debt_payments dp WHERE dp.debt_id=d.id),0)
        ELSE 0 END),0) AS payable
      FROM debts d
    ''', const []);
    final debtCash = await _one(db, '''
      SELECT
        COALESCE(SUM(CASE WHEN d.direction='receivable' THEN p.amount ELSE 0 END),0) AS collections,
        COALESCE(SUM(CASE WHEN d.direction='payable' THEN p.amount ELSE 0 END),0) AS supplier_payments
      FROM debt_payments p JOIN debts d ON d.id=p.debt_id
      ${paymentFilter.sql}
    ''', paymentFilter.args);

    final salesTotal = _int(sales['sales']);
    final cogsTotal = _int(costs['cogs']);
    final expenseTotal = _int(expenses['total']);
    final gross = salesTotal - cogsTotal;
    final net = gross - expenseTotal;
    final cashIn = _int(sales['cash_sales']) + _int(debtCash['collections']);
    final cashOut = _int(purchases['paid']) + _int(debtCash['supplier_payments']) + expenseTotal;

    return {
      'sales': salesTotal,
      'cash_sales': _int(sales['cash_sales']),
      'credit_sales': _int(sales['credit_sales']),
      'cogs': cogsTotal,
      'gross_profit': gross,
      'expenses': expenseTotal,
      'net_profit': net,
      'purchases': _int(purchases['total']),
      'purchase_paid': _int(purchases['paid']),
      'inventory_value': _int(inventory['value']),
      'inventory_units': _int(inventory['units']),
      'receivable': _int(debts['receivable']),
      'payable': _int(debts['payable']),
      'collections': _int(debtCash['collections']),
      'supplier_payments': _int(debtCash['supplier_payments']),
      'cash_in': cashIn,
      'cash_out': cashOut,
      'net_cash_flow': cashIn - cashOut,
      'missing_cost_lines': _int(costs['missing_cost_lines']),
    };
  }

  Future<Map<String, Object?>> _one(DatabaseExecutor db, String sql, List<Object?> args) async {
    final rows = await db.rawQuery(sql, args);
    return rows.isEmpty ? <String, Object?>{} : rows.first;
  }

  int _int(Object? value) => (value as num? ?? 0).round();

  _Filter _dateFilter(String column, DateTime? from, DateTime? to) {
    final clauses = <String>[];
    final args = <Object?>[];
    if (from != null) {
      clauses.add('$column >= ?');
      args.add(DateTime(from.year, from.month, from.day).toIso8601String());
    }
    if (to != null) {
      clauses.add('$column < ?');
      args.add(DateTime(to.year, to.month, to.day).add(const Duration(days: 1)).toIso8601String());
    }
    return _Filter(clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}', args);
  }

}

class _Filter {
  final String sql;
  final List<Object?> args;
  const _Filter(this.sql, this.args);
}
