import 'package:flutter/material.dart';

import '../screens/auth/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/pin_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/customers/customer_list_screen.dart';
import '../screens/customers/customer_form_screen.dart';
import '../screens/customers/customer_detail_screen.dart';
import '../screens/products/product_list_screen.dart';
import '../screens/products/product_form_screen.dart';
import '../screens/sales/sales_entry_screen.dart';
import '../screens/sales/sales_history_screen.dart';
import '../screens/payments/payment_entry_screen.dart';
import '../screens/payments/payment_history_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/stock/stock_screen.dart';
import '../screens/settings/settings_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String pin = '/pin';
  static const String dashboard = '/dashboard';
  static const String customers = '/customers';
  static const String customerForm = '/customers/form';
  static const String customerDetail = '/customers/detail';
  static const String products = '/products';
  static const String productForm = '/products/form';
  static const String salesEntry = '/sales/entry';
  static const String salesHistory = '/sales/history';
  static const String paymentEntry = '/payments/entry';
  static const String paymentHistory = '/payments/history';
  static const String reports = '/reports';
  static const String stock = '/stock';
  static const String settings = '/settings';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(const SplashScreen(), settings);
      case login:
        return _buildRoute(const LoginScreen(), settings);
      case pin:
        return _buildRoute(const PinScreen(), settings);
      case dashboard:
        return _buildRoute(const DashboardScreen(), settings);
      case customers:
        return _buildRoute(const CustomerListScreen(), settings);
      case customerForm:
        return _buildRoute(
          CustomerFormScreen(customer: settings.arguments as dynamic),
          settings,
        );
      case customerDetail:
        return _buildRoute(
          CustomerDetailScreen(customerId: settings.arguments as String),
          settings,
        );
      case products:
        return _buildRoute(const ProductListScreen(), settings);
      case productForm:
        return _buildRoute(
          ProductFormScreen(product: settings.arguments as dynamic),
          settings,
        );
      case salesEntry:
        return _buildRoute(
          SalesEntryScreen(customerId: settings.arguments as String?),
          settings,
        );
      case salesHistory:
        return _buildRoute(const SalesHistoryScreen(), settings);
      case paymentEntry:
        return _buildRoute(
          PaymentEntryScreen(customerId: settings.arguments as String?),
          settings,
        );
      case paymentHistory:
        return _buildRoute(const PaymentHistoryScreen(), settings);
      case reports:
        return _buildRoute(const ReportsScreen(), settings);
      case stock:
        return _buildRoute(const StockScreen(), settings);
      case AppRoutes.settings:
        return _buildRoute(const SettingsScreen(), settings);
      default:
        return _buildRoute(const DashboardScreen(), settings);
    }
  }

  static PageRouteBuilder _buildRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOut;
        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(position: animation.drive(tween), child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
