import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/customer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../utils/app_theme.dart';

class CustomerFormScreen extends StatefulWidget {
  final Customer? customer;
  const CustomerFormScreen({super.key, this.customer});
  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _altMobileCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _isSaving = false;
  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final c = widget.customer!;
      _shopNameCtrl.text = c.shopName;
      _ownerNameCtrl.text = c.ownerName;
      _mobileCtrl.text = c.mobile;
      _altMobileCtrl.text = c.alternateMobile ?? '';
      _addressCtrl.text = c.address;
      _areaCtrl.text = c.area;
      _gstCtrl.text = c.gstNumber ?? '';
      _notesCtrl.text = c.notes ?? '';
    }
  }

  @override
  void dispose() {
    _shopNameCtrl.dispose(); _ownerNameCtrl.dispose(); _mobileCtrl.dispose();
    _altMobileCtrl.dispose(); _addressCtrl.dispose(); _areaCtrl.dispose();
    _gstCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final uid = context.read<AuthProvider>().userId ?? '';
    final provider = context.read<CustomerProvider>();
    final now = DateTime.now();
    final customer = Customer(
      id: _isEditing ? widget.customer!.id : const Uuid().v4(),
      shopName: _shopNameCtrl.text.trim(),
      ownerName: _ownerNameCtrl.text.trim(),
      mobile: _mobileCtrl.text.trim(),
      alternateMobile: _altMobileCtrl.text.trim().isEmpty ? null : _altMobileCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      area: _areaCtrl.text.trim(),
      gstNumber: _gstCtrl.text.trim().isEmpty ? null : _gstCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      totalSales: _isEditing ? widget.customer!.totalSales : 0,
      totalPaid: _isEditing ? widget.customer!.totalPaid : 0,
      createdAt: _isEditing ? widget.customer!.createdAt : now,
      updatedAt: now,
    );
    // FIX: pass uid to provider
    bool success = _isEditing
        ? await provider.updateCustomer(uid, customer)
        : await provider.addCustomer(uid, customer);
    setState(() => _isSaving = false);
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_isEditing ? 'Customer updated!' : 'Customer added!'),
            backgroundColor: AppTheme.primaryGreen));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Error saving customer. Please try again.'),
            backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Customer' : 'Add Customer')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionHeader('Shop Information', Icons.store),
            const SizedBox(height: 12),
            _buildField(controller: _shopNameCtrl, label: 'Shop Name *', icon: Icons.store_outlined,
                validator: (v) => v == null || v.trim().isEmpty ? 'Shop name is required' : null),
            const SizedBox(height: 12),
            _buildField(controller: _ownerNameCtrl, label: 'Owner Name *', icon: Icons.person_outline,
                validator: (v) => v == null || v.trim().isEmpty ? 'Owner name is required' : null),
            const SizedBox(height: 24),
            _sectionHeader('Contact Details', Icons.phone),
            const SizedBox(height: 12),
            _buildField(controller: _mobileCtrl, label: 'Mobile Number *', icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Mobile number is required';
                  if (v.trim().length < 10) return 'Enter valid mobile number';
                  return null;
                }),
            const SizedBox(height: 12),
            _buildField(controller: _altMobileCtrl, label: 'Alternate Mobile (Optional)',
                icon: Icons.phone_callback_outlined, keyboardType: TextInputType.phone),
            const SizedBox(height: 24),
            _sectionHeader('Address', Icons.location_on),
            const SizedBox(height: 12),
            _buildField(controller: _addressCtrl, label: 'Full Address *', icon: Icons.home_outlined, maxLines: 2,
                validator: (v) => v == null || v.trim().isEmpty ? 'Address is required' : null),
            const SizedBox(height: 12),
            _buildField(controller: _areaCtrl, label: 'Area / Location *', icon: Icons.place_outlined,
                validator: (v) => v == null || v.trim().isEmpty ? 'Area is required' : null),
            const SizedBox(height: 24),
            _sectionHeader('Business Details (Optional)', Icons.business),
            const SizedBox(height: 12),
            _buildField(controller: _gstCtrl, label: 'GST Number (Optional)', icon: Icons.receipt_long_outlined),
            const SizedBox(height: 12),
            _buildField(controller: _notesCtrl, label: 'Notes (Optional)', icon: Icons.note_outlined, maxLines: 3),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(_isEditing ? 'Update Customer' : 'Add Customer'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) => Row(children: [
    Icon(icon, size: 18, color: AppTheme.primaryGreen), const SizedBox(width: 8),
    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.primaryGreen)),
  ]);

  Widget _buildField({required TextEditingController controller, required String label,
      required IconData icon, TextInputType? keyboardType, int maxLines = 1, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller, keyboardType: keyboardType,
      maxLines: maxLines, validator: validator,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }
}
