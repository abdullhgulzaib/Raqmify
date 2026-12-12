import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_palette.dart';

enum StatusChipType {
  unpaid,
  partiallyPaid,
  underReview,
  verified,
  rejected,
}

/// Unified status chip for transaction and split settlements.
class StatusChip extends StatelessWidget {
  final StatusChipType type;
  final String? label;
  final bool compact;

  const StatusChip({
    super.key,
    required this.type,
    this.label,
    this.compact = false,
  });

  const StatusChip.unpaid({
    super.key,
    this.label,
    this.compact = false,
  }) : type = StatusChipType.unpaid;

  const StatusChip.partiallyPaid({
    super.key,
    this.label,
    this.compact = false,
  }) : type = StatusChipType.partiallyPaid;

  const StatusChip.underReview({
    super.key,
    this.label,
    this.compact = false,
  }) : type = StatusChipType.underReview;

  const StatusChip.verified({
    super.key,
    this.label,
    this.compact = false,
  }) : type = StatusChipType.verified;

  const StatusChip.rejected({
    super.key,
    this.label,
    this.compact = false,
  }) : type = StatusChipType.rejected;

  /// Parses status strings such as 'Unpaid', 'PartiallyPaid', 'UnderReview', 'Verified', 'Settled', 'Rejected'
  factory StatusChip.fromStatus(
    String? rawStatus, {
    Key? key,
    String? customLabel,
    bool compact = false,
  }) {
    final normalized = (rawStatus ?? '').trim().toLowerCase().replaceAll('_', '').replaceAll(' ', '');
    StatusChipType type;
    if (normalized == 'verified' || normalized == 'settled' || normalized == 'paid') {
      type = StatusChipType.verified;
    } else if (normalized == 'partiallypaid' || normalized == 'partlypaid') {
      type = StatusChipType.partiallyPaid;
    } else if (normalized == 'underreview' || normalized == 'pending' || normalized == 'review') {
      type = StatusChipType.underReview;
    } else if (normalized == 'rejected' || normalized == 'declined') {
      type = StatusChipType.rejected;
    } else {
      type = StatusChipType.unpaid;
    }

    return StatusChip(
      key: key,
      type: type,
      label: customLabel ?? _defaultLabelFor(type, rawStatus),
      compact: compact,
    );
  }

  static String _defaultLabelFor(StatusChipType type, String? rawStatus) {
    if (type == StatusChipType.partiallyPaid) {
      return 'Partly paid';
    }
    if (rawStatus != null && rawStatus.trim().isNotEmpty) {
      if (rawStatus == 'UnderReview') return 'Under review';
      return rawStatus;
    }
    switch (type) {
      case StatusChipType.unpaid:
        return 'Unpaid';
      case StatusChipType.partiallyPaid:
        return 'Partly paid';
      case StatusChipType.underReview:
        return 'Under review';
      case StatusChipType.verified:
        return 'Verified';
      case StatusChipType.rejected:
        return 'Rejected';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    final Color bgColor;
    final Color borderColor;
    final Color fgColor;
    final IconData iconData;
    final String defaultText;

    switch (type) {
      case StatusChipType.unpaid:
        bgColor = palette.goldSoft;
        borderColor = palette.goldBorder;
        fgColor = palette.goldText;
        iconData = Icons.schedule_rounded;
        defaultText = 'Unpaid';
        break;
      case StatusChipType.partiallyPaid:
        bgColor = palette.goldSoft;
        borderColor = palette.goldBorder;
        fgColor = palette.goldText;
        iconData = Icons.timelapse_rounded;
        defaultText = 'Partly paid';
        break;
      case StatusChipType.underReview:
        bgColor = palette.goldSoft;
        borderColor = palette.goldBorder;
        fgColor = palette.goldText;
        iconData = Icons.hourglass_top_rounded;
        defaultText = 'Under review';
        break;
      case StatusChipType.verified:
        bgColor = palette.tealSoft;
        borderColor = palette.primary.withValues(alpha: 0.30);
        fgColor = palette.primary;
        iconData = Icons.check_circle_outline_rounded;
        defaultText = 'Verified';
        break;
      case StatusChipType.rejected:
        bgColor = palette.error.withValues(alpha: 0.14);
        borderColor = palette.error.withValues(alpha: 0.30);
        fgColor = palette.error;
        iconData = Icons.cancel_outlined;
        defaultText = 'Rejected';
        break;
    }

    final displayText = label ?? defaultText;

    return Semantics(
      label: 'Status $displayText',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 4,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: borderColor,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              iconData,
              size: compact ? 11 : 13,
              color: fgColor,
            ),
            SizedBox(width: compact ? 3 : 5),
            Text(
              displayText,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fgColor,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
