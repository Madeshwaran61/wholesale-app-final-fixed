import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/stock_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';
import '../../widgets/summary_card.dart';
import '../../widgets/recent_transaction_tile.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedNavIndex = 0;
  final currencyFormat =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    // FIX: Ensure data is loaded with the correct userId (handles the
    // case where dashboard is reached after login, not just splash)
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final uid = context.read<AuthProvider>().userId;
    if (uid == null) return;
    context.read<CustomerProvider>().loadCustomers(uid);
    context.read<SaleProvider>().loadSales(uid);
    context.read<PaymentProvider>().loadPayments(uid);
    context.read<ProductProvider>().loadProducts(uid);
    context.read<StockProvider>().loadProducts(uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Wholesale Manager',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(
              DateFormat('EEEE, dd MMM yyyy').format(DateTime.now()),
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.normal,
                  color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(),
              const SizedBox(height: 20),
              _buildQuickActions(),
              const SizedBox(height: 20),
              _buildRevenueChart(),
              const SizedBox(height: 20),
              _buildLowStockAlerts(),
              const SizedBox(height: 20),
              _buildRecentTransactions(),
              const SizedBox(height: 20),
              _buildTopCustomers(),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.pushNamed(context, AppRoutes.salesEntry),
        icon: const Icon(Icons.add),
        label: const Text('New Sale'),
      ),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildSummaryCards() {
    return Consumer3<CustomerProvider, SaleProvider, PaymentProvider>(
      builder: (context, customers, sales, payments, _) {
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: "Today's Sales",
                    value: currencyFormat.format(sales.getTodaySales()),
                    icon: Icons.trending_up,
                    color: AppTheme.primaryGreen,
                    subtitle: '${sales.getTodaySalesCount()} orders',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryCard(
                    title: 'Outstanding',
                    value: currencyFormat
                        .format(customers.getTotalOutstanding()),
                    icon: Icons.account_balance_wallet_outlined,
                    color: AppTheme.overdueRed,
                    subtitle: '${customers.getOverdueCount()} pending',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'Collected Today',
                    value: currencyFormat
                        .format(payments.getTodayCollection()),
                    icon: Icons.payments_outlined,
                    color: AppTheme.partialOrange,
                    subtitle: 'Cash + UPI',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryCard(
                    title: 'Total Customers',
                    value: customers.customers.length.toString(),
                    icon: Icons.store_outlined,
                    color: const Color(0xFF1565C0),
                    subtitle: '${customers.getActiveCount()} active',
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {'icon': Icons.add_shopping_cart, 'label': 'New Sale', 'route': AppRoutes.salesEntry, 'color': AppTheme.primaryGreen},
      {'icon': Icons.payment, 'label': 'Payment', 'route': AppRoutes.paymentEntry, 'color': AppTheme.partialOrange},
      {'icon': Icons.people_outline, 'label': 'Customers', 'route': AppRoutes.customers, 'color': const Color(0xFF1565C0)},
      {'icon': Icons.inventory_2_outlined, 'label': 'Products', 'route': AppRoutes.products, 'color': const Color(0xFF6A1B9A)},
      {'icon': Icons.bar_chart, 'label': 'Reports', 'route': AppRoutes.reports, 'color': const Color(0xFF00838F)},
      {'icon': Icons.warehouse_outlined, 'label': 'Stock', 'route': AppRoutes.stock, 'color': const Color(0xFFAD1457)},
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.1),
          itemCount: actions.length,
          itemBuilder: (context, index) {
            final a = actions[index];
            return GestureDetector(
              onTap: () => Navigator.pushNamed(context, a['route'] as String),
              child: Container(
                decoration: BoxDecoration(
                  color: (a['color'] as Color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: (a['color'] as Color).withOpacity(0.2)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(a['icon'] as IconData, color: a['color'] as Color, size: 30),
                    const SizedBox(height: 6),
                    Text(a['label'] as String,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: a['color'] as Color),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRevenueChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Monthly Revenue', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => Navigator.pushNamed(context, AppRoutes.reports), child: const Text('View All')),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: Consumer<SaleProvider>(
                builder: (context, sp, _) {
                  final d = sp.getMonthlyRevenueData();
                  return BarChart(BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: d.isEmpty ? 10000 : d.reduce((a, b) => a > b ? a : b) * 1.2,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                          currencyFormat.format(rod.toY),
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, m) {
                          const months = ['J','F','M','A','M','J','J','A','S','O','N','D'];
                          if (v.toInt() < months.length) return Text(months[v.toInt()], style: const TextStyle(fontSize: 11));
                          return const Text('');
                        },
                      )),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(d.length, (i) => BarChartGroupData(
                      x: i,
                      barRods: [BarChartRodData(toY: d[i], color: AppTheme.primaryGreen, width: 20, borderRadius: BorderRadius.circular(4))],
                    )),
                  ));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLowStockAlerts() {
    return Consumer<StockProvider>(
      builder: (context, sp, _) {
        final low = sp.getLowStockProducts();
        if (low.isEmpty) return const SizedBox.shrink();
        return Card(
          color: AppTheme.overdueRed.withOpacity(0.08),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.warning_amber_rounded, color: AppTheme.overdueRed),
                  const SizedBox(width: 8),
                  Text('Low Stock Alert (${low.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.overdueRed)),
                ]),
                const SizedBox(height: 8),
                ...low.take(3).map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.name, style: const TextStyle(fontSize: 14)),
                      Text('${p.stockQuantity} ${p.unitType}',
                          style: const TextStyle(color: AppTheme.overdueRed, fontWeight: FontWeight.w600)),
                    ],
                  ),
                )),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecentTransactions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Transactions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            TextButton(onPressed: () => Navigator.pushNamed(context, AppRoutes.salesHistory), child: const Text('See All')),
          ],
        ),
        const SizedBox(height: 8),
        Consumer<SaleProvider>(
          builder: (context, sp, _) {
            final recent = sp.sales.take(5).toList();
            if (recent.isEmpty) return const Center(child: Text('No recent transactions'));
            return Column(children: recent.map((s) => RecentTransactionTile(sale: s)).toList());
          },
        ),
      ],
    );
  }

  Widget _buildTopCustomers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Top Customers', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            TextButton(onPressed: () => Navigator.pushNamed(context, AppRoutes.customers), child: const Text('See All')),
          ],
        ),
        const SizedBox(height: 8),
        Consumer<CustomerProvider>(
          builder: (context, cp, _) {
            return Column(
              children: cp.getTopCustomers(5).asMap().entries.map((e) {
                final c = e.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primaryGreen,
                      child: Text('${e.key + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    title: Text(c.shopName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(c.area),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(currencyFormat.format(c.totalSales),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                        if (c.outstandingBalance > 0)
                          Text('Due: ${currencyFormat.format(c.outstandingBalance)}',
                              style: const TextStyle(fontSize: 11, color: AppTheme.overdueRed)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.dashboard_outlined, 'Home', 0),
          _navItem(Icons.people_outline, 'Customers', 1),
          const SizedBox(width: 40),
          _navItem(Icons.receipt_long_outlined, 'Sales', 2),
          _navItem(Icons.bar_chart_outlined, 'Reports', 3),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final sel = _selectedNavIndex == index;
    return InkWell(
      onTap: () {
        setState(() => _selectedNavIndex = index);
        switch (index) {
          case 1: Navigator.pushNamed(context, AppRoutes.customers); break;
          case 2: Navigator.pushNamed(context, AppRoutes.salesHistory); break;
          case 3: Navigator.pushNamed(context, AppRoutes.reports); break;
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: sel ? AppTheme.primaryGreen : Colors.grey),
          Text(label, style: TextStyle(fontSize: 11, color: sel ? AppTheme.primaryGreen : Colors.grey)),
        ],
      ),
    );
  }
}
