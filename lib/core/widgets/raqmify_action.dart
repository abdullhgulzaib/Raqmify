// lib/core/widgets/raqmify_action.dart
// Keeps the Rise loader on screen until an action has really finished.
// Depends on raqmify_motion.dart (same folder).
import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'raqmify_motion.dart';

/// Runs [task] and shows the Rise loader while it is pending.
///  - The loader appears only if the task takes longer than [showAfter] (no flicker on fast calls).
///  - Once shown it stays at least [minVisible] (no blink).
///  - Touches and the back button are blocked while it runs.
///  - Returns what [task] returned. If [timeout] passes it returns false (the request itself is not cancelled,
///    so show a neutral message such as "Taking longer than usual, please check again").
///  - If [showSuccess] and the task returned true, plays the Rise success animation once, then closes.
/// Adapt the bool to your Result type, for example:
///   final ok = await runWithRise(context,
///       () async => (await provider.deleteGroup(id)) is Success,
///       message: 'Deleting group');
///   if (!ok && context.mounted) { /* show the provider.errorMessage in a snackbar */ }
Future<bool> runWithRise(
  BuildContext context,
  Future<bool> Function() task, {
  bool showSuccess = false,
  String? message,
  Duration showAfter = const Duration(milliseconds: 250),
  Duration minVisible = const Duration(milliseconds: 700),
  Duration timeout = const Duration(seconds: 25),
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  var open = false;
  final started = DateTime.now();

  final timer = Timer(showAfter, () {
    if (!navigator.mounted) return;
    open = true;
    final scrimColor = AppPalette.of(navigator.context).scrim;
    showDialog<void>(
      context: navigator.context,
      barrierDismissible: false,
      useRootNavigator: true,
      barrierColor: scrimColor,
      builder: (_) => PopScope(
        canPop: false,
        child: _RiseCard(message: message, child: const RaqmifyLoader(size: 56)),
      ),
    );
  });

  var ok = false;
  try {
    ok = await task().timeout(timeout, onTimeout: () => false);
  } catch (_) {
    ok = false;
  }
  timer.cancel();

  if (open) {
    final shown = DateTime.now().difference(started) - showAfter;
    if (shown < minVisible) await Future<void>.delayed(minVisible - shown);
    if (navigator.mounted) navigator.pop();
  }

  if (ok && showSuccess && navigator.mounted) {
    final scrimColor = AppPalette.of(navigator.context).scrim;
    await showDialog<void>(
      context: navigator.context,
      barrierDismissible: false,
      useRootNavigator: true,
      barrierColor: scrimColor,
      builder: (dialogContext) => _RiseCard(
        message: message,
        child: RaqmifySuccess(
          size: 96,
          onDone: () => Future<void>.delayed(const Duration(milliseconds: 350), () {
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          }),
        ),
      ),
    );
  }
  return ok;
}

class _RiseCard extends StatelessWidget {
  const _RiseCard({required this.child, this.message});
  final Widget child;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Center(
      child: Material(
        color: palette.elevated,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              child,
              if (message != null) ...[
                const SizedBox(height: 16),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: palette.text,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
