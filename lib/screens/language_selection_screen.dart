import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/language_service.dart';
import 'session_gate.dart';

/// Decides whether to show the first-launch language screen.
class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  late final Future<Widget> _initialScreen;

  @override
  void initState() {
    super.initState();
    _initialScreen = _loadInitialScreen();
  }

  Future<Widget> _loadInitialScreen() async {
    final prefs = await SharedPreferences.getInstance();

    final completed = prefs.getBool('language_selection_completed') ?? false;

    if (completed) {
      final savedLanguage = prefs.getString('selected_language') ?? 'English';

      const supportedLanguages = {'English', 'Khmer', 'Chinese'};

      LanguageService.setDefaultLanguage(
        supportedLanguages.contains(savedLanguage) ? savedLanguage : 'English',
      );

      return const SessionGate();
    }

    return const LanguageSelectionScreen();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _initialScreen,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Unable to load app settings. Please restart the app.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return snapshot.data ?? const SessionGate();
      },
    );
  }
}

/// Shown only before the user completes first-launch language selection.
class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String _selectedLanguage = 'English';
  bool _isSaving = false;

  String get _title {
    switch (_selectedLanguage) {
      case 'Khmer':
        return 'ជ្រើសរើសភាសា';
      case 'Chinese':
        return '选择语言';
      default:
        return 'Choose Your Language';
    }
  }

  String get _subtitle {
    switch (_selectedLanguage) {
      case 'Khmer':
        return 'សូមជ្រើសរើសភាសាដើម្បីបន្ត';
      case 'Chinese':
        return '请选择语言以继续';
      default:
        return 'Select a language to continue';
    }
  }

  String get _continueLabel {
    switch (_selectedLanguage) {
      case 'Khmer':
        return 'បន្ត';
      case 'Chinese':
        return '继续';
      default:
        return 'Continue';
    }
  }

  Future<void> _continue() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('selected_language', _selectedLanguage);

      await prefs.setBool('language_selection_completed', true);

      // Apply the choice before opening the existing session flow.
      LanguageService.setDefaultLanguage(_selectedLanguage);

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const SessionGate()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('Could not save language selection: $e');

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your selection. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Icon(
                      Icons.language_rounded,
                      size: 46,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'E-Wallet',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _subtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: RadioGroup<String>(
                      groupValue: _selectedLanguage,
                      onChanged: (value) {
                        if (_isSaving || value == null) return;

                        setState(() {
                          _selectedLanguage = value;
                        });
                      },
                      child: const Column(
                        children: [
                          RadioListTile<String>(
                            value: 'English',
                            title: Text('English'),
                            secondary: Text('🇬🇧'),
                          ),
                          Divider(height: 1),
                          RadioListTile<String>(
                            value: 'Khmer',
                            title: Text('ភាសាខ្មែរ'),
                            secondary: Text('🇰🇭'),
                          ),
                          Divider(height: 1),
                          RadioListTile<String>(
                            value: 'Chinese',
                            title: Text('中文'),
                            secondary: Text('🇨🇳'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _isSaving ? null : _continue,
                      child: _isSaving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_continueLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
