import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/logic/money.dart';
import '../../../core/network/result.dart';
import '../../../core/widgets/raqmify_action.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/net_settlement_model.dart';
import '../../../models/split_expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/split_provider.dart';

const Color _viewerBackdrop = Colors.black; // brand-surface
const Color _viewerBadgeBg = Color(0xA6000000); // brand-surface
const Color _viewerControlInk = Colors.white; // brand-surface

class SettlementProofModal {
  // Helper to convert an image file to a base64 data URL string
  static Future<String?> _fileToBase64DataUrl(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > 1.5 * 1024 * 1024) {
      throw Exception('Receipt image size exceeds 1.5 MB. Please select a smaller photo.');
    }
    final isPng = file.path.toLowerCase().endsWith('.png');
    final mime = isPng ? 'image/png' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  // Helper widget to display either base64 or network image safely
  static Widget _buildImageWidget(
    String imageUrl, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (imageUrl.startsWith('data:image')) {
      try {
        final commaIdx = imageUrl.indexOf(',');
        final base64Str = commaIdx != -1 ? imageUrl.substring(commaIdx + 1) : imageUrl;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => _buildImageErrorPlaceholder(),
        );
      } catch (_) {
        return _buildImageErrorPlaceholder();
      }
    } else if (imageUrl.startsWith('http')) {
      return Image.network(
        imageUrl,
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildImageErrorPlaceholder(),
      );
    }
    return _buildImageErrorPlaceholder();
  }

  static Widget _buildImageErrorPlaceholder() {
    return Builder(
      builder: (context) {
        final palette = AppPalette.of(context);
        return Container(
          height: 80,
          color: palette.inputFill,
          alignment: Alignment.center,
          child: Text(
            'Receipt image could not be loaded',
            style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
          ),
        );
      },
    );
  }

  // --- 1. Net Settlement Submission Dialog (Debtor) ---
  static void showSubmitNetSettlementProof({
    required BuildContext context,
    required String toUserId,
    required String creditorName,
    required double amount,
    double? totalNetBalance,
    String? groupId,
    required String currentUserId,
  }) {
    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final effectiveNet = totalNetBalance ?? amount;
    final payingMoney = Money.fromRupees(amount);
    final netMoney = Money.fromRupees(effectiveNet);
    final remainingPaisa = (netMoney.paisa - payingMoney.paisa).clamp(0, netMoney.paisa);
    final remainingMoney = Money.fromPaisa(remainingPaisa);
    final isPartial = remainingPaisa > 0;
    final tidController = TextEditingController();
    final noteController = TextEditingController();
    String method = 'Easypaisa';
    XFile? pickedReceipt;
    bool isSubmitting = false;
    String? errorMessage;
    final picker = ImagePicker();

    showDialog(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final palette = AppPalette.of(ctx);

          Future<void> pickImage(ImageSource source) async {
            try {
              final file = await picker.pickImage(
                source: source,
                imageQuality: 80,
                maxWidth: 1280,
                maxHeight: 1280,
              );
              if (file != null) {
                setDialogState(() {
                  pickedReceipt = file;
                  errorMessage = null;
                });
              }
            } catch (_) {
              setDialogState(() {
                errorMessage = 'Could not access camera or gallery.';
              });
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              isPartial ? 'Submit Partial Payment' : 'Settle Net Balance',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.goldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.goldBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment to $creditorName',
                          style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Paying ${payingMoney.format()} of ${netMoney.format()}',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.goldText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Remaining after this payment: ${remainingMoney.format()}',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    dropdownColor: palette.elevated,
                    style: GoogleFonts.outfit(fontSize: 14, color: palette.text),
                    decoration: const InputDecoration(
                      labelText: 'Payment Method',
                    ),
                    items: ['Easypaisa', 'JazzCash', 'Bank Transfer', 'Cash', 'Raast', 'SadaPay', 'NayaPay'].map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(m, style: TextStyle(color: palette.text)),
                      );
                    }).toList(),
                    onChanged: isSubmitting
                        ? null
                        : (val) {
                            if (val != null) setDialogState(() => method = val);
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tidController,
                    enabled: !isSubmitting,
                    style: TextStyle(color: palette.text),
                    decoration: const InputDecoration(
                      hintText: 'Transaction ID / TID (e.g. EP-9831772)',
                      prefixIcon: Icon(AppIcons.receipt),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    enabled: !isSubmitting,
                    style: TextStyle(color: palette.text),
                    decoration: const InputDecoration(
                      hintText: 'Note (Optional, e.g. Sent via Raast)',
                      prefixIcon: Icon(Icons.note_alt_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Receipt Picture Section
                  Text(
                    'Payment Receipt / Screenshot',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.secondary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (pickedReceipt == null) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.primary,
                              side: BorderSide(color: palette.borderStrong),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: Text('Gallery', style: GoogleFonts.outfit(fontSize: 12)),
                            onPressed: isSubmitting ? null : () => pickImage(ImageSource.gallery),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.primary,
                              side: BorderSide(color: palette.borderStrong),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.camera_alt_outlined, size: 18),
                            label: Text('Camera', style: GoogleFonts.outfit(fontSize: 12)),
                            onPressed: isSubmitting ? null : () => pickImage(ImageSource.camera),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: palette.inputFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.borderStrong),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(pickedReceipt!.path),
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pickedReceipt!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ready to attach',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: palette.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove receipt image',
                            icon: Icon(Icons.close_rounded, size: 18, color: palette.error),
                            onPressed: isSubmitting
                                ? null
                                : () => setDialogState(() => pickedReceipt = null),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: palette.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final tid = tidController.text.trim();
                        if (tid.isEmpty && pickedReceipt == null) {
                          setDialogState(() {
                            errorMessage = 'Please enter a Transaction ID or attach a receipt image.';
                          });
                          return;
                        }

                        setDialogState(() {
                          isSubmitting = true;
                          errorMessage = null;
                        });

                        String? base64Img;
                        if (pickedReceipt != null) {
                          try {
                            base64Img = await _fileToBase64DataUrl(pickedReceipt!);
                          } catch (err) {
                            setDialogState(() {
                              isSubmitting = false;
                              errorMessage = err.toString().replaceAll('Exception: ', '');
                            });
                            return;
                          }
                        }

                        if (!ctx.mounted) return;

                        Result<SettlementModel>? settlementResult;
                        final ok = await runWithRise(
                          ctx,
                          () async {
                            settlementResult = await splitProvider.createSettlement(
                              toUserId: toUserId,
                              groupId: groupId,
                              amount: amount,
                              method: method,
                              transactionId: tid,
                              imageUrl: base64Img,
                              senderNote: noteController.text.trim(),
                              currentUserId: currentUserId,
                            );
                            return settlementResult?.isSuccess ?? false;
                          },
                          message: 'Sending proof',
                          showSuccess: false,
                        );

                        if (!ctx.mounted) return;

                        if (ok && (settlementResult?.isSuccess ?? false)) {
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            final palette = AppPalette.of(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Settlement proof submitted for Rs ${amount.toStringAsFixed(2)}. Awaiting verification.',
                                  style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                                ),
                                backgroundColor: palette.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: palette.border),
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } else {
                          final failMsg = settlementResult?.failureOrNull?.message ?? 'Failed to submit settlement proof.';
                          setDialogState(() {
                            isSubmitting = false;
                            if (failMsg.toLowerCase().contains('balance changed')) {
                              errorMessage = 'Balances changed, please review the new amount.';
                            } else {
                              errorMessage = failMsg;
                            }
                          });
                        }
                      },
                child: isSubmitting
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: palette.onPrimary),
                      )
                    : const Text('Submit Settlement'),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- 2. Net Settlement Review Dialog (Creditor) ---
  static void showReviewNetSettlement({
    required BuildContext context,
    required SettlementModel settlement,
    required String currentUserId,
    double? currentNetBalance,
  }) {
    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
    bool isProcessing = false;
    String? inlineError;

    final paidMoney = Money.fromRupees(settlement.amount);
    final effectiveNetMoney = currentNetBalance != null && currentNetBalance > 0
        ? Money.fromRupees(currentNetBalance)
        : Money.fromRupees(settlement.amount + settlement.remainingAfter);
    final remainingPaisa = currentNetBalance != null && currentNetBalance > 0
        ? (effectiveNetMoney.paisa - paidMoney.paisa).clamp(0, effectiveNetMoney.paisa)
        : Money.fromRupees(settlement.remainingAfter).paisa;
    final remainingMoney = Money.fromPaisa(remainingPaisa);
    final isPartialReview = settlement.isPartial || remainingPaisa > 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final palette = AppPalette.of(ctx);
          final proof = settlement.proof;
          final hasProofImage = proof?.imageUrl != null && proof!.imageUrl.isNotEmpty;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Review Settlement Proof',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: palette.text),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${settlement.fromUserName} claims payment:',
                    style: GoogleFonts.outfit(fontSize: 13, color: palette.secondary),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.tealSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.primary.withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Status:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            const StatusChip.underReview(compact: true),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isPartialReview ? 'Amount:' : 'Net Amount:',
                              style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                            ),
                            Text(
                              paidMoney.format(),
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                        if (isPartialReview) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: palette.goldSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: palette.goldBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Partial payment: ${paidMoney.format()} of ${effectiveNetMoney.format()}',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: palette.goldText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Remaining after approval: ${remainingMoney.format()}',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Method:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            Text(
                              proof?.method ?? 'Easypaisa',
                              style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: palette.text),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Transaction ID:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            Text(
                              proof?.transactionId.isNotEmpty == true ? proof!.transactionId : 'None provided',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                        if (proof?.senderNote != null && proof!.senderNote.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Note:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                              Flexible(
                                child: Text(
                                  proof.senderNote,
                                  style: GoogleFonts.outfit(fontSize: 12, color: palette.text),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Receipt Picture Preview
                  if (hasProofImage) ...[
                    Text(
                      'Receipt Image (Tap to zoom)',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.secondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _showFullScreenReceipt(
                        context,
                        proof.imageUrl,
                        heroTag: 'receipt_net_${settlement.id}',
                      ),
                      child: Hero(
                        tag: 'receipt_net_${settlement.id}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              _buildImageWidget(proof.imageUrl, height: 120),
                              Container(
                                margin: const EdgeInsets.all(6),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _viewerBadgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.zoom_in_rounded, size: 14, color: _viewerControlInk),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Pinch & Zoom',
                                      style: GoogleFonts.outfit(fontSize: 12, color: _viewerControlInk, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Icon(Icons.image_not_supported_outlined, size: 16, color: palette.secondary),
                        const SizedBox(width: 6),
                        Text(
                          'No receipt image attached',
                          style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                        ),
                      ],
                    ),
                  ],

                  if (inlineError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      inlineError!,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: palette.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  Text(
                    isPartialReview
                        ? 'Verify funds received before approving. Remaining balance stays open until settled.'
                        : 'Verify funds received before approving. Approval clears mutual balances.',
                    style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.error,
                  side: BorderSide(color: palette.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isProcessing
                    ? null
                    : () async {
                        // Ask for rejection reason
                        final reasonController = TextEditingController();
                        final reasonResult = await showDialog<String>(
                          context: context,
                          builder: (rCtx) {
                            final rPalette = AppPalette.of(rCtx);
                            return AlertDialog(
                              title: Text('Reason for Rejection', style: TextStyle(color: rPalette.text)),
                              content: TextField(
                                controller: reasonController,
                                style: TextStyle(color: rPalette.text),
                                decoration: const InputDecoration(
                                  hintText: 'e.g. Transaction ID not found or invalid amount',
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(rCtx),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: rPalette.error,
                                    foregroundColor: rPalette.onPrimary,
                                  ),
                                  onPressed: () => Navigator.pop(rCtx, reasonController.text.trim()),
                                  child: const Text('Reject'),
                                ),
                              ],
                            );
                          },
                        );

                        if (reasonResult == null || !ctx.mounted) return;

                        setDialogState(() {
                          isProcessing = true;
                          inlineError = null;
                        });

                        Result<void>? rejectResult;
                        final ok = await runWithRise(
                          ctx,
                          () async {
                            rejectResult = await splitProvider.verifySettlement(
                              settlementId: settlement.id,
                              approve: false,
                              reason: reasonResult,
                              currentUserId: currentUserId,
                            );
                            return rejectResult?.isSuccess ?? false;
                          },
                          message: 'Updating',
                          showSuccess: false,
                        );

                        if (!ctx.mounted) return;

                        if (ok && (rejectResult?.isSuccess ?? false)) {
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            final msgPalette = AppPalette.of(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Settlement rejected. Debtor notified to re-submit.',
                                  style: TextStyle(color: msgPalette.onPrimary),
                                ),
                                backgroundColor: msgPalette.error,
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isProcessing = false;
                            inlineError = rejectResult?.failureOrNull?.message ?? 'Failed to reject settlement.';
                          });
                        }
                      },
                child: const Text('Reject'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isProcessing
                    ? null
                    : () async {
                        setDialogState(() {
                          isProcessing = true;
                          inlineError = null;
                        });

                        Result<void>? approveResult;
                        final ok = await runWithRise(
                          ctx,
                          () async {
                            approveResult = await splitProvider.verifySettlement(
                              settlementId: settlement.id,
                              approve: true,
                              currentUserId: currentUserId,
                            );
                            return approveResult?.isSuccess ?? false;
                          },
                          message: 'Verifying payment',
                          showSuccess: true,
                        );

                        if (!ctx.mounted) return;

                        if (ok && (approveResult?.isSuccess ?? false)) {
                          // Await server confirmation, then refresh personal expenses list
                          unawaited(expenseProvider.fetchExpenses());
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            final palette = AppPalette.of(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isPartialReview
                                      ? 'Partial payment approved. ${remainingMoney.format()} remaining.'
                                      : 'Settlement approved! All mutual debts cleared and recorded.',
                                  style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                                ),
                                backgroundColor: palette.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: palette.border),
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isProcessing = false;
                            inlineError = approveResult?.failureOrNull?.message ?? 'Failed to approve settlement.';
                          });
                        }
                      },
                child: isProcessing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: palette.onPrimary),
                      )
                    : Text(isPartialReview ? 'Approve Payment' : 'Approve & Clear'),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- 3. Per-Split Proof Submission Dialog (Activity View) ---
  static void showSubmitProof({
    required BuildContext context,
    required String expenseId,
    required String expenseTitle,
    required String creditorName,
    required double amount,
    required String userId,
  }) {
    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final tidController = TextEditingController();
    String method = 'Easypaisa';
    XFile? pickedReceipt;
    bool isSubmitting = false;
    String? errorMessage;
    final picker = ImagePicker();

    showDialog(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final palette = AppPalette.of(ctx);

          Future<void> pickImage(ImageSource source) async {
            try {
              final file = await picker.pickImage(
                source: source,
                imageQuality: 80,
                maxWidth: 1280,
                maxHeight: 1280,
              );
              if (file != null) {
                setDialogState(() {
                  pickedReceipt = file;
                  errorMessage = null;
                });
              }
            } catch (_) {
              setDialogState(() {
                errorMessage = 'Could not access camera or gallery.';
              });
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Submit Settlement Proof',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.goldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.goldBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Settling share for "$expenseTitle":',
                          style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rs ${amount.toStringAsFixed(2)} owed to $creditorName',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.goldText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    dropdownColor: palette.elevated,
                    style: GoogleFonts.outfit(fontSize: 14, color: palette.text),
                    decoration: const InputDecoration(
                      labelText: 'Payment Method',
                    ),
                    items: ['Easypaisa', 'JazzCash', 'Bank Transfer', 'Cash', 'Raast', 'SadaPay', 'NayaPay'].map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(m, style: TextStyle(color: palette.text)),
                      );
                    }).toList(),
                    onChanged: isSubmitting
                        ? null
                        : (val) {
                            if (val != null) setDialogState(() => method = val);
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tidController,
                    enabled: !isSubmitting,
                    style: TextStyle(color: palette.text),
                    decoration: const InputDecoration(
                      hintText: 'Transaction ID / Receipt # (e.g. EP-9831772)',
                      prefixIcon: Icon(AppIcons.receipt),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Receipt Picture Section
                  Text(
                    'Payment Receipt / Screenshot',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.secondary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (pickedReceipt == null) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.primary,
                              side: BorderSide(color: palette.borderStrong),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: Text('Gallery', style: GoogleFonts.outfit(fontSize: 12)),
                            onPressed: isSubmitting ? null : () => pickImage(ImageSource.gallery),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.primary,
                              side: BorderSide(color: palette.borderStrong),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.camera_alt_outlined, size: 18),
                            label: Text('Camera', style: GoogleFonts.outfit(fontSize: 12)),
                            onPressed: isSubmitting ? null : () => pickImage(ImageSource.camera),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: palette.inputFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.borderStrong),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(pickedReceipt!.path),
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pickedReceipt!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ready to attach',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: palette.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove receipt image',
                            icon: Icon(Icons.close_rounded, size: 18, color: palette.error),
                            onPressed: isSubmitting
                                ? null
                                : () => setDialogState(() => pickedReceipt = null),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: palette.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final tid = tidController.text.trim();
                        if (tid.isEmpty && pickedReceipt == null) {
                          setDialogState(() {
                            errorMessage = 'Please enter a Transaction ID or attach a receipt image.';
                          });
                          return;
                        }

                        setDialogState(() {
                          isSubmitting = true;
                          errorMessage = null;
                        });

                        String? base64Img;
                        if (pickedReceipt != null) {
                          try {
                            base64Img = await _fileToBase64DataUrl(pickedReceipt!);
                          } catch (err) {
                            setDialogState(() {
                              isSubmitting = false;
                              errorMessage = err.toString().replaceAll('Exception: ', '');
                            });
                            return;
                          }
                        }

                        if (!ctx.mounted) return;

                        Result<void>? submitResult;
                        final ok = await runWithRise(
                          ctx,
                          () async {
                            submitResult = await splitProvider.submitProof(
                              expenseId: expenseId,
                              userId: userId,
                              transactionId: tid,
                              paymentMethod: method,
                              imageUrl: base64Img,
                            );
                            return submitResult?.isSuccess ?? false;
                          },
                          message: 'Sending proof',
                          showSuccess: false,
                        );

                        if (!ctx.mounted) return;

                        if (ok && (submitResult?.isSuccess ?? false)) {
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            final palette = AppPalette.of(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Proof TID $tid submitted for verification.',
                                  style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                                ),
                                backgroundColor: palette.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: palette.border),
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isSubmitting = false;
                            errorMessage = submitResult?.failureOrNull?.message ?? 'Failed to submit proof. Try again.';
                          });
                        }
                      },
                child: isSubmitting
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: palette.onPrimary),
                      )
                    : const Text('Submit Proof'),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- 4. Per-Split Proof Review Dialog (Activity View) ---
  static void showReviewProof({
    required BuildContext context,
    required SplitExpenseModel expense,
    required SplitMemberShare share,
  }) {
    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
    bool isProcessing = false;
    String? inlineError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final palette = AppPalette.of(ctx);
          final hasProofImage = share.proofImageUrl != null && share.proofImageUrl!.isNotEmpty;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Review Settlement Proof',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: palette.text),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${share.name} claims payment for "${expense.title}":',
                    style: GoogleFonts.outfit(fontSize: 13, color: palette.secondary),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.tealSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.primary.withValues(alpha: 0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Status:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            StatusChip.fromStatus(share.status, compact: true),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Amount Claimed:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            Text(
                              'Rs ${share.amount.toStringAsFixed(2)}',
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Method:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            Text(
                              share.paymentMethod ?? 'Easypaisa',
                              style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: palette.text),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Transaction ID:', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            Text(
                              share.proofTid ?? 'None',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Receipt Picture Preview
                  if (hasProofImage) ...[
                    Text(
                      'Receipt Image (Tap to zoom)',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.secondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _showFullScreenReceipt(
                        context,
                        share.proofImageUrl!,
                        heroTag: 'receipt_split_${expense.id}_${share.userId}',
                      ),
                      child: Hero(
                        tag: 'receipt_split_${expense.id}_${share.userId}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              _buildImageWidget(share.proofImageUrl!, height: 120),
                              Container(
                                margin: const EdgeInsets.all(6),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _viewerBadgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.zoom_in_rounded, size: 14, color: _viewerControlInk),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Pinch & Zoom',
                                      style: GoogleFonts.outfit(fontSize: 12, color: _viewerControlInk, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Icon(Icons.image_not_supported_outlined, size: 16, color: palette.secondary),
                        const SizedBox(width: 6),
                        Text(
                          'No receipt image attached',
                          style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                        ),
                      ],
                    ),
                  ],

                  if (inlineError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      inlineError!,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: palette.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  Text(
                    'Verify against your wallet or bank statement before confirming.',
                    style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.error,
                  side: BorderSide(color: palette.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isProcessing
                    ? null
                    : () async {
                        setDialogState(() {
                          isProcessing = true;
                          inlineError = null;
                        });

                        Result<void>? rejectResult;
                        final ok = await runWithRise(
                          ctx,
                          () async {
                            rejectResult = await splitProvider.verifyProof(
                              expenseId: expense.id,
                              userId: share.userId,
                              approve: false,
                            );
                            return rejectResult?.isSuccess ?? false;
                          },
                          message: 'Updating',
                          showSuccess: false,
                        );

                        if (!ctx.mounted) return;

                        if (ok && (rejectResult?.isSuccess ?? false)) {
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            final msgPalette = AppPalette.of(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Payment marked as rejected.',
                                  style: TextStyle(color: msgPalette.onPrimary),
                                ),
                                backgroundColor: msgPalette.error,
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isProcessing = false;
                            inlineError = rejectResult?.failureOrNull?.message ?? 'Failed to reject proof.';
                          });
                        }
                      },
                child: const Text('Reject'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isProcessing
                    ? null
                    : () async {
                        setDialogState(() {
                          isProcessing = true;
                          inlineError = null;
                        });

                        Result<void>? approveResult;
                        final ok = await runWithRise(
                          ctx,
                          () async {
                            approveResult = await splitProvider.verifyProof(
                              expenseId: expense.id,
                              userId: share.userId,
                              approve: true,
                            );
                            return approveResult?.isSuccess ?? false;
                          },
                          message: 'Verifying payment',
                          showSuccess: true,
                        );

                        if (!ctx.mounted) return;

                        if (ok && (approveResult?.isSuccess ?? false)) {
                          // Refresh personal expenses list
                          unawaited(expenseProvider.fetchExpenses());
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            final palette = AppPalette.of(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Payment verified and marked Settled.',
                                  style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                                ),
                                backgroundColor: palette.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: palette.border),
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isProcessing = false;
                            inlineError = approveResult?.failureOrNull?.message ?? 'Failed to verify payment.';
                          });
                        }
                      },
                child: isProcessing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: palette.onPrimary),
                      )
                    : const Text('Verify & Settle'),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- Full Screen Zoomable Viewer ---
  static void _showFullScreenReceipt(BuildContext context, String imageUrl, {String? heroTag}) {
    showDialog(
      context: context,
      builder: (ctx) {
        final palette = AppPalette.of(ctx);
        return Dialog(
          backgroundColor: _viewerBackdrop,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: heroTag != null
                      ? Hero(
                          tag: heroTag,
                          child: _buildImageWidget(imageUrl, fit: BoxFit.contain),
                        )
                      : _buildImageWidget(imageUrl, fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.scrim,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    tooltip: 'Close preview',
                    icon: const Icon(Icons.close_rounded, color: _viewerControlInk, size: 28),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
