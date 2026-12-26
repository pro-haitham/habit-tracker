import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/app_settings.dart';
import '../services/auth_service.dart';
import '../services/security_service.dart';

class AppLockScreen extends StatefulWidget {
  final String storedPinHash;
  final ThemeColors themeColors;
  final VoidCallback onUnlocked;

  const AppLockScreen({
    super.key,
    required this.storedPinHash,
    required this.themeColors,
    required this.onUnlocked,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final List<String> _enteredPin = [];
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _tryBiometrics();
  }

  Future<void> _tryBiometrics() async {
    final success = await AuthService.instance.authenticateBiometrics();
    if (success) {
      widget.onUnlocked();
    }
  }

  void _onKeyPress(String digit) async {
    if (_enteredPin.length < 4) {
      setState(() {
        _error = false;
        _enteredPin.add(digit);
      });

      if (_enteredPin.length == 4) {
        final pin = _enteredPin.join();
        final isValid = await SecurityService.verifyPin(pin, widget.storedPinHash);
        if (isValid) {
          widget.onUnlocked();
        } else {
          setState(() {
            _error = true;
            _enteredPin.clear();
          });
        }
      }
    }
  }

  void _onDelete() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin.removeLast();
        _error = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: widget.themeColors.backgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: widget.themeColors.textColor,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.translate('enter_pin'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'serif',
                    fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                    color: widget.themeColors.textColor,
                  ),
                ),
                const SizedBox(height: 20),
                // PIN Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _enteredPin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? widget.themeColors.textColor
                            : widget.themeColors.outlineColor.withValues(alpha: 0.2),
                        border: Border.all(color: widget.themeColors.textColor),
                      ),
                    );
                  }),
                ),
                if (_error) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Invalid PIN. Try again.',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 32),
                // Keypad Grid
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 3,
                  childAspectRatio: 1.4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    ...List.generate(9, (i) => _buildKey('${i + 1}')),
                    IconButton(
                      icon: Icon(Icons.fingerprint, color: widget.themeColors.textColor),
                      onPressed: _tryBiometrics,
                    ),
                    _buildKey('0'),
                    IconButton(
                      icon: Icon(Icons.backspace, color: widget.themeColors.textColor),
                      onPressed: _onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKey(String digit) {
    return InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: () => _onKeyPress(digit),
      child: Center(
        child: Text(
          digit,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: widget.themeColors.textColor,
          ),
        ),
      ),
    );
  }
}
