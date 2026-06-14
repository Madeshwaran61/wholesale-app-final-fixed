import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/customer_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/payment_provider.dart';
import '../../utils/app_theme.dart';
import '../../models/customer.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    // No explicit load needed — data already loaded by dashboard/splash
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        bottom: TabBar(
          controller: _tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Sales'),
            Tab(text: 'Customers'),
            Tab(text: 'Overview'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _SalesReportTab(currency: _currency),
          _CustomerReportTab(currency: _currency),
          _OverviewTab(currency: _currency),
        ],
      ),
    );
  }
}

class _SalesReportTab extends StatelessWidget {
  final NumberFormat currency;
  const _SalesReportTab({required this.currency});

  @override
  Widget build(BuildContext context) {
    return Consumer<SaleProvider>(
      builder: (context, provider, _) {
        final sales = provider.sales;
        final today = DateTime.now();

        // Period totals
        final todaySales = sales.where((s) =>
          s.saleDate.day == today.day && s.saleDate.month == today.month && s.saleDate.year == today.year
        ).fold(0.0, (sum, s) => sum + s.netAmount);

        final weekSales = sales.where((s) =>
          s.saleDate.isAfter(today.subtract(const Duration(days: 7)))
        ).fold(0.0, (sum, s) => sum + s.netAmount);

        final monthSales = sales.where((s) =>
          s.saleDate.month == today.month && s.saleDate.year == today.year
        ).fold(0.0, (sum, s) => sum + s.netAmount);

        final yearSales = sales.where((s) =>
          s.saleDate.year == today.year
        ).fold(0.0, (sum, s) => sum + s.netAmount);

        // Monthly chart data
        final monthlyData = provider.getMonthlyRevenueData();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Period cards
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _PeriodCard('Today', currency.format(todaySales), Icons.today, AppTheme.primaryGreen),
                _PeriodCard('This Week', currency.format(weekSales), Icons.view_week, Colors.blue),
                _PeriodCard('This Month', currency.format(monthSales), Icons.calendar_month, Colors.purple),
                _PeriodCard('This Year', currency.format(yearSales), Icons.bar_chart, Colors.teal),
              ],
            ),
            const SizedBox(height: 20),
            // Monthly chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Monthly Revenue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 200,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: monthlyData.isEmpty ? 10000 : monthlyData.reduce((a, b) => a > b ? a : b) * 1.2,
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                                currency.format(rod.toY),
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, _) {
                                  const months = ['J','F','M','A','M','J','J','A','S','O','N','D'];
                                  if (value.toInt() < months.length) {
                                    return Text(months[value.toInt()], style: const TextStyle(fontSize: 10));
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(
                            monthlyData.length,
                            (i) => BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: monthlyData[i],
                                  color: AppTheme.primaryGreen,
                                  width: 16,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Top products
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Top Products', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 12),
                    ...provider.getTopProducts(5).map((entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.inventory_2_outlined, size: 16, color: AppTheme.primaryGreen),
                              const SizedBox(width: 8),
                              Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w500)),
                            ],
                          ),
                          Text(currency.format(entry.value),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CustomerReportTab extends StatelessWidget {
  final NumberFormat currency;
  const _CustomerReportTab({required this.currency});

  @override
  Widget build(BuildContext context) {
    return Consumer<CustomerProvider>(
      builder: (context, provider, _) {
        final customers = provider.customers;
        final paid = customers.where((c) => c.outstandingBalance <= 0).length;
        final partial = customers.where((c) => c.outstandingBalance > 0 && c.outstandingBalance < c.totalSales * 0.5).length;
        final overdue = customers.where((c) => c.outstandingBalance >= c.totalSales * 0.5 && c.outstandingBalance > 0).length;
        final totalOutstanding = provider.getTotalOutstanding();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Status summary
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 12),
                    _statusRow('Fully Paid', paid, AppTheme.paidGreen),
                    _statusRow('Partial Due', partial, AppTheme.partialOrange),
                    _statusRow('Overdue', overdue, AppTheme.overdueRed),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Outstanding', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(currency.format(totalOutstanding),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.overdueRed, fontSize: 16)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Outstanding list
            const Text('Outstanding Balances', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            ...() {
                final sorted = customers
                    .where((c) => c.outstandingBalance > 0)
                    .toList()
                  ..sort((a, b) => b.outstandingBalance.compareTo(a.outstandingBalance));
                final top20 = sorted.take(20).toList();
                return List<Widget>.generate(top20.length, (idx) {
                  final c = top20[idx];
                  final Color color;
                  if (c.balanceStatus == BalanceStatus.paid) {
                    color = AppTheme.paidGreen;
                  } else if (c.balanceStatus == BalanceStatus.partial) {
                    color = AppTheme.partialOrange;
                  } else {
                    color = AppTheme.overdueRed;
                  }
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: color.withOpacity(0.1),
                        child: Text(c.shopName.isNotEmpty ? c.shopName[0] : '?', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(c.shopName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${c.area} • ${c.mobile}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(currency.format(c.outstandingBalance),
                              style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                          Text('of ${currency.format(c.totalSales)}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  );
                });
              }(),
          ],
        );
      },
    );
  }

  Widget _statusRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label),
          const Spacer(),
          Text('$count customers', style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final NumberFormat currency;
  const _OverviewTab({required this.currency});

  @override
  Widget build(BuildContext context) {
    return Consumer3<SaleProvider, PaymentProvider, CustomerProvider>(
      builder: (context, sales, payments, customers, _) {
        final totalRevenue = sales.sales.fold(0.0, (sum, s) => sum + s.netAmount);
        final totalCollected = payments.payments.fold(0.0, (sum, p) => sum + p.amount);
        final outstanding = customers.getTotalOutstanding();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Business Overview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    _overviewRow('Total Revenue', currency.format(totalRevenue), AppTheme.primaryGreen),
                    _overviewRow('Total Collected', currency.format(totalCollected), AppTheme.paidGreen),
                    _overviewRow('Outstanding', currency.format(outstanding), AppTheme.overdueRed),
                    const Divider(),
                    _overviewRow('Total Customers', '${customers.customers.length}', Colors.blue),
                    _overviewRow('Total Transactions', '${sales.sales.length}', Colors.purple),
                    _overviewRow('Total Payments', '${payments.payments.length}', Colors.teal),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _overviewRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 15)),
        ],
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  final String period;
  final String value;
  final IconData icon;
  final Color color;
  const _PeriodCard(this.period, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
              Text(period, style: TextStyle(fontSize: 12, color: color.withOpacity(0.8))),
            ],
          ),
        ],
      ),
    );
  }
}
