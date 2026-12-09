// lib/core/widgets/raqmify_refresh_indicator.dart
// Pull-to-refresh indicator showing Raqmify's signature Rise loader.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'raqmify_motion.dart';

class RaqmifyRefreshIndicator extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const RaqmifyRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  State<RaqmifyRefreshIndicator> createState() => _RaqmifyRefreshIndicatorState();
}

class _RaqmifyRefreshIndicatorState extends State<RaqmifyRefreshIndicator> {
  bool _isRefreshing = false;
  double _dragOffset = 0.0;
  static const double _kDragTarget = 65.0;

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    if (notification is ScrollUpdateNotification) {
      if (!_isRefreshing && notification.metrics.extentBefore == 0) {
        if (notification.scrollDelta != null && notification.scrollDelta! < 0) {
          setState(() {
            _dragOffset = (_dragOffset - notification.scrollDelta!)
                .clamp(0.0, _kDragTarget * 1.4);
          });
        }
      }
    } else if (notification is OverscrollNotification) {
      if (!_isRefreshing && notification.overscroll < 0) {
        setState(() {
          _dragOffset = (_dragOffset - notification.overscroll)
              .clamp(0.0, _kDragTarget * 1.4);
        });
      }
    } else if (notification is ScrollEndNotification) {
      if (!_isRefreshing) {
        if (_dragOffset >= _kDragTarget) {
          _startRefresh();
        } else if (_dragOffset > 0) {
          _cancelDrag();
        }
      }
    }
    return false;
  }

  void _startRefresh() async {
    setState(() {
      _isRefreshing = true;
      _dragOffset = _kDragTarget;
    });
    unawaited(HapticFeedback.lightImpact());

    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
          _dragOffset = 0.0;
        });
      }
    }
  }

  void _cancelDrag() {
    setState(() {
      _dragOffset = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final progress = (_dragOffset / _kDragTarget).clamp(0.0, 1.0);
    final isShowing = _isRefreshing || _dragOffset > 10;

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: Stack(
        children: [
          widget.child,
          if (isShowing)
            Positioned(
              top: 10 + (_dragOffset * 0.4).clamp(0.0, 32.0),
              left: 0,
              right: 0,
              child: Center(
                child: Opacity(
                  opacity: _isRefreshing ? 1.0 : progress,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF1E2826) : Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: dark ? 0.35 : 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const RaqmifyLoader(size: 28),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
