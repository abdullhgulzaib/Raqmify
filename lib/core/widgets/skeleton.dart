import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_palette.dart';
import 'raqmify_motion.dart';

/// Base animated shimmer bone widget (no external packages, respects accessibility animations).
class SkeletonBone extends StatefulWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxShape shape;

  const SkeletonBone({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 8,
    this.shape = BoxShape.rectangle,
  });

  const SkeletonBone.circular({
    super.key,
    required double size,
  })  : width = size,
        height = size,
        borderRadius = size / 2,
        shape = BoxShape.circle;

  @override
  State<SkeletonBone> createState() => _SkeletonBoneState();
}

class _SkeletonBoneState extends State<SkeletonBone> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();

    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppPalette.of(context);

    final baseColor = isDark
        ? palette.card.withValues(alpha: 0.9)
        : palette.border;
    final highlightColor = isDark
        ? palette.borderStrong.withValues(alpha: 0.6)
        : palette.inputFill;

    if (disableAnimations) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: baseColor,
          shape: widget.shape,
          borderRadius: widget.shape == BoxShape.circle
              ? null
              : BorderRadius.circular(widget.borderRadius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1.2, 0),
              end: Alignment(_animation.value, 0),
              colors: [baseColor, highlightColor, baseColor],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton placeholder for the Dashboard hero balance card.
class SkeletonDashboardCard extends StatelessWidget {
  const SkeletonDashboardCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.scrim.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBone(width: 110, height: 16),
              SkeletonBone.circular(size: 32),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBone(width: 180, height: 36, borderRadius: 10),
          SizedBox(height: 12),
          SkeletonBone(width: 130, height: 22, borderRadius: 12),
          SizedBox(height: 20),
          Divider(height: 1),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: SkeletonBone(height: 42, borderRadius: 12)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBone(height: 42, borderRadius: 12)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBone(height: 42, borderRadius: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton placeholder for the SplitVault summary card on the Dashboard.
class SkeletonSplitSummaryCard extends StatelessWidget {
  const SkeletonSplitSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.scrim.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBone(width: 120, height: 18),
              SkeletonBone(width: 60, height: 14),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: SkeletonBone(height: 60, borderRadius: 14)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBone(height: 60, borderRadius: 14)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton list tile matching personal expenses or split activity tiles.
class SkeletonExpenseTile extends StatelessWidget {
  const SkeletonExpenseTile({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.scrim.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        children: [
          SkeletonBone(width: 42, height: 42, borderRadius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBone(width: 130, height: 15, borderRadius: 6),
                SizedBox(height: 6),
                SkeletonBone(width: 80, height: 11, borderRadius: 4),
              ],
            ),
          ),
          SkeletonBone(width: 65, height: 18, borderRadius: 6),
        ],
      ),
    );
  }
}

/// Skeleton list placeholder for expenses tab.
class SkeletonExpenseList extends StatelessWidget {
  final int itemCount;
  final EdgeInsets? padding;

  const SkeletonExpenseList({
    super.key,
    this.itemCount = 6,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: padding ?? const EdgeInsets.symmetric(vertical: 8),
      itemCount: itemCount,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (_, index) => const SkeletonExpenseTile(),
    );
  }
}

/// Skeleton card for SplitVault Living Groups.
class SkeletonGroupTile extends StatelessWidget {
  const SkeletonGroupTile({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.scrim.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBone(width: 44, height: 44, borderRadius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 140, height: 16, borderRadius: 6),
                    SizedBox(height: 6),
                    SkeletonBone(width: 90, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              SkeletonBone(width: 50, height: 22, borderRadius: 8),
            ],
          ),
          SizedBox(height: 14),
          Divider(height: 1),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBone(width: 100, height: 13, borderRadius: 4),
              SkeletonBone(width: 70, height: 15, borderRadius: 6),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton card for SplitVault pairwise Net Balances.
class SkeletonBalanceTile extends StatelessWidget {
  const SkeletonBalanceTile({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.scrim.withValues(alpha: isDark ? 0.2 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBone.circular(size: 40),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 120, height: 15, borderRadius: 6),
                    SizedBox(height: 6),
                    SkeletonBone(width: 80, height: 11, borderRadius: 4),
                  ],
                ),
              ),
              SkeletonBone(width: 75, height: 20, borderRadius: 6),
            ],
          ),
          SizedBox(height: 12),
          Divider(height: 1),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBone(width: 110, height: 13, borderRadius: 4),
              SkeletonBone(width: 85, height: 28, borderRadius: 8),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact inline indicator shown in headers when refreshing cached or existing data (S5).
class SyncStatusRow extends StatelessWidget {
  const SyncStatusRow({super.key, this.label = 'Syncing'});
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RaqmifyLoader(size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: palette.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm gold-tinted offline banner shown when a network refresh fails over cached data (S5).
class OfflineCacheBanner extends StatelessWidget {
  const OfflineCacheBanner({
    super.key,
    required this.lastSyncedAt,
    required this.onRetry,
    required this.onDismiss,
  });

  final DateTime? lastSyncedAt;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final timeStr = lastSyncedAt != null
        ? DateFormat('hh:mm a').format(lastSyncedAt!)
        : 'earlier';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.goldSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.goldBorder),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: palette.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Showing saved data from $timeStr',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: palette.goldText,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: palette.goldText,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(48, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Retry'),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, size: 16, color: palette.goldText),
            tooltip: 'Dismiss notice',
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
