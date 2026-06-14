import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _pin = '';
  String _confirmPin = '';
  bool _isSettingPin = false;
  bool _waitingConfirm = false;
  static const _pinKey = 'app_pin';

  @override
  void initState() {
    super.initState();
    _checkPin();
  }

  Future<void> _checkPin() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_pinKey);
    if (saved == null) setState(() => _isSettingPin = true);
  }

  void _addDigit(String d) {
    if (_pin.length < 4) setState(() => _pin += d);
    if (_pin.length == 4) _validatePin();
  }

  void _deleteDigit() {
    if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _validatePin() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_isSettingPin) {
      if (!_waitingConfirm) {
        setState(() { _confirmPin = _pin; _pin = ''; _waitingConfirm = true; });
      } else {
        if (_pin == _confirmPin) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_pinKey, _pin);
          if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
        } else {
          setState(() { _pin = ''; _confirmPin = ''; _waitingConfirm = false; });
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PINs do not match. Try again.'), backgroundColor: AppTheme.overdueRed));
        }
      }
    } else {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_pinKey);
      if (_pin == saved) {
        if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
      } else {
        setState(() => _pin = '');
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wrong PIN'), backgroundColor: AppTheme.overdueRed));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isSettingPin
        ? (_waitingConfirm ? 'Confirm PIN' : 'Set PIN')
        : 'Enter PIN';

    return Scaffold(
      backgroundColor: AppTheme.primaryGreen,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock, size: 60, color: Colors.white),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 20, height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length ? Colors.white : Colors.white38,
                ),
              )),
            ),
            const SizedBox(height: 48),
            ...['1 2 3', '4 5 6', '7 8 9'].map((row) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: row.split(' ').map((d) => _PinButton(digit: d, onTap: () => _addDigit(d))).toList(),
              ),
            )),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 80),
                  _PinButton(digit: '0', onTap: () => _addDigit('0')),
                  SizedBox(
                    width: 80,
                    height: 64,
                    child: IconButton(
                      icon: const Icon(Icons.backspace_outlined, color: Colors.white, size: 28),
                      onPressed: _deleteDigit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinButton extends StatelessWidget {
  final String digit;
  final VoidCallback onTap;
  const _PinButton({required this.digit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80, height: 64,
        alignment: Alignment.center,
        child: Text(digit, style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
