import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/settings_repository.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../practice/widgets/big_keypad.dart';
import '../../l10n/l10n.dart';

/// Asks for the parent PIN and returns whether the parent area may open.
///
/// On first use there is no PIN yet, so the dialog sets one up instead of
/// asking for one - that way there is no default PIN written down anywhere
/// for a child to look up.
Future<bool> requireAdminPin(BuildContext context) async {
  final passed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PinDialog(),
  );
  return passed ?? false;
}

/// Starts the "choose a PIN" dialog directly, for "PIN ändern".
///
/// Unlike the first-time setup [requireAdminPin] falls into when there is no
/// PIN yet, the old one is not cleared beforehand: [setAdminPin] only
/// overwrites it once the new one has been entered twice, so aborting this
/// dialog - or the parent area closing itself out from under it - leaves the
/// previous PIN in place instead of leaving none at all.
Future<bool> changeAdminPin(BuildContext context) async {
  final changed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PinDialog(initialStep: _Step.choose),
  );
  return changed ?? false;
}

enum _Step { verify, choose, repeat }

enum _PinError { wrong, mismatch }

class _PinDialog extends ConsumerStatefulWidget {
  /// Skips [_decideStep] and starts here instead, for [changeAdminPin]. Null
  /// means [requireAdminPin]'s usual case: ask the repository whether a PIN
  /// exists yet.
  final _Step? initialStep;

  const _PinDialog({this.initialStep});

  @override
  ConsumerState<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends ConsumerState<_PinDialog> {
  _Step? _step;
  String _input = '';
  String _firstEntry = '';
  _PinError? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialStep != null) {
      _step = widget.initialStep;
    } else {
      _decideStep();
    }
  }

  Future<void> _decideStep() async {
    final exists = await ref.read(settingsRepositoryProvider).hasAdminPin();
    if (mounted) {
      setState(() => _step = exists ? _Step.verify : _Step.choose);
    }
  }

  void _press(int digit) {
    if (_input.length >= adminPinLength) return;
    setState(() {
      _error = null;
      _input += '$digit';
    });
    if (_input.length == adminPinLength) _submit();
  }

  void _backspace() {
    if (_input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  Future<void> _submit() async {
    if (_input.length < adminPinLength) return;
    final entered = _input;
    final settings = ref.read(settingsRepositoryProvider);

    switch (_step!) {
      case _Step.verify:
        if (await settings.checkAdminPin(entered)) {
          if (mounted) Navigator.of(context).pop(true);
        } else {
          setState(() {
            _input = '';
            _error = _PinError.wrong;
          });
        }
      case _Step.choose:
        setState(() {
          _firstEntry = entered;
          _input = '';
          _step = _Step.repeat;
        });
      case _Step.repeat:
        if (entered == _firstEntry) {
          await settings.setAdminPin(entered);
          if (mounted) Navigator.of(context).pop(true);
        } else {
          setState(() {
            _input = '';
            _firstEntry = '';
            _step = _Step.choose;
            _error = _PinError.mismatch;
          });
        }
    }
  }

  (String, String) _labels(AppLocalizations l10n) => switch (_step!) {
        _Step.verify => (l10n.pinTitleVerify, l10n.pinHintEnter),
        _Step.choose => (
            l10n.pinTitleSetup,
            l10n.pinHintChoose(adminPinLength)
          ),
        _Step.repeat => (l10n.pinTitleSetup, l10n.pinHintRepeat),
      };

  @override
  Widget build(BuildContext context) {
    if (_step == null) {
      return const Dialog(
        child: SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final (title, hint) = _labels(context.l10n);
    final preferences =
        ref.watch(preferencesProvider).value ?? const AppPreferences();

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 6),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < adminPinLength; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _input.length
                              ? AppColors.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: _error == null
                                ? AppColors.divider
                                : AppColors.wrong,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(
                height: 34,
                child: _error == null
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          switch (_error!) {
                            _PinError.wrong => context.l10n.pinWrong,
                            _PinError.mismatch => context.l10n.pinMismatch,
                          },
                          style: const TextStyle(
                            fontSize: 18,
                            color: AppColors.wrong,
                          ),
                        ),
                      ),
              ),
              SizedBox(
                height: 380,
                // No green key: the fourth digit submits the PIN by itself,
                // so the only moment it could ever be pressed is on an
                // incomplete entry, where it does nothing.
                child: BigKeypad(
                  haptics: preferences.haptics,
                  showSubmit: false,
                  onDigit: _press,
                  onBackspace: _backspace,
                  onSubmit: _submit,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  context.l10n.commonCancel,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
