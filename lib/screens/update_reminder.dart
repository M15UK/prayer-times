import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_update.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';

/// [child], with a pop-up over it when a newer version of the app is out:
/// looked for as the app opens and each time it comes back to the front.
class UpdateReminder extends StatefulWidget {
  const UpdateReminder({
    super.key,
    required this.check,
    required this.openDownload,
    required this.child,
  });

  final UpdateCheck check;
  final Future<void> Function() openDownload;
  final Widget child;

  @override
  State<UpdateReminder> createState() => _UpdateReminderState();
}

class _UpdateReminderState extends State<UpdateReminder>
    with WidgetsBindingObserver {
  var _isAsking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_remind());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_remind());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _remind() async {
    if (_isAsking) return;
    _isAsking = true;
    try {
      if (!await widget.check.isDue()) return;
      // Never over another page, such as a prayer alert or a question.
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      widget.check.told();
      final wantsUpdate = await showDialog<bool>(
        context: context,
        barrierColor: _veil,
        builder: (_) => const _UpdateCard(),
      );
      if (wantsUpdate == true) await widget.openDownload();
    } finally {
      _isAsking = false;
    }
  }

  /// Dims the page a little, so the glass stands out from it.
  static const _veil = Color(0x59000000);

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Update available" on the same dark glass as the compass's notice. Closes
/// with true for Update.
class _UpdateCard extends StatelessWidget {
  const _UpdateCard();

  static const _width = 300.0;
  static final _corners = BorderRadius.circular(32);

  /// Enough that the times behind can't be read through the words.
  static final _frost = ImageFilter.blur(sigmaX: 18, sigmaY: 18);

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _width),
          child: ClipRRect(
            borderRadius: _corners,
            child: BackdropFilter(
              filter: _frost,
              child: ColoredBox(
                color: glass,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        text.updateAvailable,
                        textAlign: TextAlign.center,
                        style: onGlass(
                          context,
                          theme.titleLarge,
                          FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          _button(context, text.updateLater, answer: false),
                          const SizedBox(width: 10),
                          _button(context, text.updateNow, answer: true),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(BuildContext context, String label, {required bool answer}) {
    final ink = answer ? solidGlass : Colors.white;
    return Expanded(
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: answer
              ? Colors.white
              : Colors.white.withValues(alpha: 0.14),
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        onPressed: () => Navigator.of(context).pop(answer),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: onGlass(
              context,
              Theme.of(context).textTheme.titleMedium,
              answer ? FontWeight.w500 : FontWeight.w400,
              ink: ink,
            ),
          ),
        ),
      ),
    );
  }
}
