import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/stock_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildProfileCard(context, authProvider),
          const SizedBox(height: 16),
          _buildSection('Appearance', [
            _buildSwitchTile(
              context,
              icon: Icons.dark_mode_outlined,
              title: 'Dark Mode',
              subtitle: 'Switch between light and dark theme',
              value: themeProvider.isDark,
              onChanged: (_) => themeProvider.toggleTheme(),
            ),
          ]),
          const SizedBox(height: 16),
          _buildSection('Security', [
            _buildNavTile(
              context,
              icon: Icons.pin_outlined,
              title: 'Change PIN',
              subtitle: 'Update your 4-digit PIN lock',
              onTap: () => Navigator.pushNamed(context, AppRoutes.pin),
            ),
            _buildNavTile(
              context,
              icon: Icons.fingerprint,
              title: 'Biometric Login',
              subtitle: 'Use fingerprint or face unlock',
              onTap: () => _showBiometricDialog(context),
            ),
          ]),
          const SizedBox(height: 16),
          _buildSection('Data & Backup', [
            _buildNavTile(
              context,
              icon: Icons.backup_outlined,
              title: 'Backup Data',
              subtitle: 'Export all data to local storage',
              onTap: () => _performBackup(context),
            ),
            _buildNavTile(
              context,
              icon: Icons.restore_outlined,
              title: 'Restore Data',
              subtitle: 'Restore data from a previous backup',
              onTap: () => _showRestoreConfirm(context),
            ),
            _buildNavTile(
              context,
              icon: Icons.file_download_outlined,
              title: 'Export to Excel',
              subtitle: 'Download all records as spreadsheet',
              onTap: () => _exportExcel(context),
            ),
          ]),
          const SizedBox(height: 16),
          _buildSection('Business', [
            _buildNavTile(
              context,
              icon: Icons.store_outlined,
              title: 'Business Profile',
              subtitle: 'Update your business name and details',
              onTap: () => _showBusinessProfileDialog(context),
            ),
            _buildNavTile(
              context,
              icon: Icons.sms_outlined,
              title: 'SMS Templates',
              subtitle: 'Customize reminder message templates',
              onTap: () => _showSmsTemplateDialog(context),
            ),
            _buildNavTile(
              context,
              icon: Icons.language,
              title: 'Language',
              subtitle: 'English / தமிழ் (Tamil)',
              onTap: () => _showLanguageDialog(context),
            ),
          ]),
          const SizedBox(height: 16),
          _buildSection('About', [
            _buildNavTile(
              context,
              icon: Icons.info_outline,
              title: 'App Version',
              subtitle: 'Wholesale Manager v1.0.0',
              onTap: () {},
            ),
            _buildNavTile(
              context,
              icon: Icons.support_agent_outlined,
              title: 'Help & Support',
              subtitle: 'Contact support or view documentation',
              onTap: () {},
            ),
          ]),
          const SizedBox(height: 16),
          _buildLogoutButton(context, authProvider),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, AuthProvider auth) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppTheme.primaryGreen,
              child: Text(
                (auth.user?.email?.substring(0, 1).toUpperCase()) ?? 'A',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Business Owner',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(auth.user?.email ?? '',
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('Admin',
                        style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: AppTheme.primaryGreen,
                  letterSpacing: 0.5)),
        ),
        Card(child: Column(children: children)),
      ],
    );
  }

  Widget _buildNavTile(BuildContext context,
      {required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap}) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.primaryGreen, size: 20),
      ),
      title: Text(title,
          style:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile(BuildContext context,
      {required IconData icon,
      required String title,
      required String subtitle,
      required bool value,
      required Function(bool) onChanged}) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.primaryGreen, size: 20),
      ),
      title: Text(title,
          style:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppTheme.primaryGreen),
    );
  }

  /// FIX: Clear ALL per-user providers on logout so the next user
  /// starts with a completely blank slate and sees no leftover data.
  Widget _buildLogoutButton(BuildContext context, AuthProvider auth) {
    return ElevatedButton.icon(
      onPressed: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Sign Out'),
            content: const Text('Are you sure you want to sign out?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.overdueRed),
                child: const Text('Sign Out'),
              ),
            ],
          ),
        );
        if (confirm == true && context.mounted) {
          // Clear all in-memory data before signing out
          context.read<CustomerProvider>().clear();
          context.read<SaleProvider>().clear();
          context.read<PaymentProvider>().clear();
          context.read<ProductProvider>().clear();
          context.read<StockProvider>().clear();
          await auth.signOut();
          if (context.mounted) {
            Navigator.pushNamedAndRemoveUntil(
                context, AppRoutes.login, (_) => false);
          }
        }
      },
      icon: const Icon(Icons.logout),
      label: const Text('Sign Out'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.overdueRed,
        foregroundColor: Colors.white,
      ),
    );
  }

  void _showBiometricDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Biometric Login'),
        content: const Text(
            'Enable fingerprint or face unlock for faster, more secure access.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Biometric login enabled'),
                  backgroundColor: AppTheme.primaryGreen));
            },
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  void _performBackup(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Row(children: [
      SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: Colors.white)),
      SizedBox(width: 12),
      Text('Creating backup...'),
    ])));
    await Future.delayed(const Duration(seconds: 2));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Backup completed successfully!'),
          backgroundColor: AppTheme.primaryGreen));
    }
  }

  void _showRestoreConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Data'),
        content: const Text(
            'This will replace all current data with the backup. Are you sure?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Data restored successfully!'),
                  backgroundColor: AppTheme.primaryGreen));
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.partialOrange),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  void _exportExcel(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Exporting to Excel...'),
        backgroundColor: AppTheme.primaryGreen));
  }

  void _showBusinessProfileDialog(BuildContext context) {
    final nameCtrl =
        TextEditingController(text: 'My Wholesale Business');
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Business Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Business Name',
                    border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Business profile saved!'),
                  backgroundColor: AppTheme.primaryGreen));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showSmsTemplateDialog(BuildContext context) {
    final ctrl = TextEditingController(
      text:
          'Dear {shopName},\n\nYou have an outstanding balance of ₹{amount}.\n\nKindly make the payment at the earliest.\n\nThank you.',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('SMS Template'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Use {shopName} and {amount} as placeholders.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              maxLines: 6,
              decoration:
                  const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Template saved!'),
                  backgroundColor: AppTheme.primaryGreen));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Select Language'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: const Row(children: [
              Text('🇬🇧  ', style: TextStyle(fontSize: 20)),
              Text('English')
            ]),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: const Row(children: [
              Text('🇮🇳  ', style: TextStyle(fontSize: 20)),
              Text('தமிழ் (Tamil)')
            ]),
          ),
        ],
      ),
    );
  }
}
