import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/habit_tracker_provider.dart';
import '../services/cloud_auth_service.dart';
import '../services/cloud_sync_service.dart';

class AccountSyncSheet extends StatefulWidget {
  const AccountSyncSheet({super.key});

  @override
  State<AccountSyncSheet> createState() => _AccountSyncSheetState();
}

class _AccountSyncSheetState extends State<AccountSyncSheet> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitForm(HabitTrackerProvider provider) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isSignUp) {
        await CloudAuthService.instance.signUpWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await CloudAuthService.instance.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }

      final user = CloudAuthService.instance.currentUser;
      if (user != null) {
        await CloudSyncService.instance.mergeInitialUserSync(
          uid: user.uid,
          onMerged: () => provider.loadHabits(),
        );
        CloudSyncService.instance.startRealtimeSync(
          uid: user.uid,
          onRemoteUpdated: () => provider.loadHabits(),
        );
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    if (_emailController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please enter your email address first.');
      return;
    }
    try {
      await CloudAuthService.instance.sendPasswordReset(email: _emailController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset link sent to your email.')),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitTrackerProvider>();
    final themeColors = provider.themeColors;
    final user = CloudAuthService.instance.currentUser;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: themeColors.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: themeColors.textColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Account & Cloud Sync',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                  fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                  color: themeColors.textColor,
                ),
              ),
              const SizedBox(height: 16),
              if (user != null) ...[
                // Signed In View
                Container(
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: themeColors.backgroundColor,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.account_circle, color: themeColors.textColor, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              user.email ?? 'Signed In User',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: themeColors.textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Status: Multi-Device Sync Active',
                        style: TextStyle(
                          fontSize: 12,
                          color: themeColors.textColor.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(Icons.sync, size: 16),
                            label: const Text('Sync Now'),
                            onPressed: () {
                              CloudSyncService.instance.pushMonthDataDebounced(
                                monthKey: provider.activeMonthKey,
                                habits: provider.habits,
                                notes: provider.currentMonthNotes,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Syncing with cloud...')),
                              );
                            },
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () async {
                              await CloudAuthService.instance.signOut();
                              CloudSyncService.instance.stopSync();
                              if (context.mounted) Navigator.pop(context);
                            },
                            child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Signed Out Form
                Text(
                  'Sign in with the same email on your other devices to sync habits automatically.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: themeColors.textColor.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _handleForgotPassword,
                      child: const Text('Forgot Password?'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColors.textColor,
                        foregroundColor: themeColors.backgroundColor,
                      ),
                      onPressed: _isLoading ? null : () => _submitForm(provider),
                      child: _isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                    ),
                  ],
                ),
                Center(
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        _isSignUp = !_isSignUp;
                        _errorMessage = null;
                      });
                    },
                    child: Text(_isSignUp ? 'Already have an account? Sign In' : 'Need an account? Create One'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
