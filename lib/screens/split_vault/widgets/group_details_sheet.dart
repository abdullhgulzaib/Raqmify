import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/network/result.dart';
import '../../../core/widgets/raqmify_action.dart';
import '../../../models/group_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/split_provider.dart';
import '../../auth/widgets/security_verification_modal.dart';

class GroupDetailsSheet extends StatefulWidget {
  final GroupModel group;
  final String currentUserId;

  const GroupDetailsSheet({
    super.key,
    required this.group,
    required this.currentUserId,
  });

  static Future<void> show(
    BuildContext context, {
    required GroupModel group,
    required String currentUserId,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GroupDetailsSheet(
        group: group,
        currentUserId: currentUserId,
      ),
    );
  }

  @override
  State<GroupDetailsSheet> createState() => _GroupDetailsSheetState();
}

class _GroupDetailsSheetState extends State<GroupDetailsSheet> {
  late GroupModel _group;
  final TextEditingController _emailController = TextEditingController();
  bool _isAddingMember = false;
  String? _memberError;

  @override
  void initState() {
    super.initState();
    _group = widget.group;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool get _isCreator =>
      _group.createdBy == widget.currentUserId ||
      _group.members.any(
        (m) => m.userId == widget.currentUserId && m.role == 'Admin',
      );

  Future<void> _handleAddMember() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _memberError = "Please enter roommate's registered email address.");
      return;
    }

    setState(() {
      _isAddingMember = true;
      _memberError = null;
    });

    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final result = await splitProvider.addMemberToGroup(_group.id, email);

    if (!mounted) return;
    setState(() => _isAddingMember = false);

    if (result.isSuccess && result.dataOrNull != null) {
      _emailController.clear();
      setState(() {
        _group = result.dataOrNull!;
        _memberError = null;
      });
      await HapticFeedback.lightImpact();
      if (!mounted) return;
      final palette = AppPalette.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Roommate linked to group successfully!',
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
    } else {
      setState(() {
        _memberError = result.failureOrNull?.message ?? 'Could not add member';
      });
    }
  }

  Future<void> _handleRemoveMember(GroupMember member) async {
    final isSelf = member.userId == widget.currentUserId;
    final palette = AppPalette.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isSelf ? 'Leave Group' : 'Remove Member',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: Text(
          isSelf
              ? 'Are you sure you want to leave "${_group.name}"?'
              : 'Are you sure you want to remove "${member.name}" from "${_group.name}"?',
          style: GoogleFonts.outfit(fontSize: 13, color: palette.secondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.error,
              foregroundColor: palette.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isSelf ? 'Leave Group' : 'Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final result = await splitProvider.removeMemberFromGroup(_group.id, member.userId);

    if (!mounted) return;

    if (result.isSuccess) {
      if (isSelf) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'You have left "${_group.name}".',
              style: TextStyle(color: palette.onPrimary),
            ),
            backgroundColor: palette.error,
          ),
        );
      } else {
        if (result.dataOrNull != null) {
          setState(() => _group = result.dataOrNull!);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '"${member.name}" removed from group.',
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.failureOrNull?.message ?? 'Could not remove member',
            style: TextStyle(color: palette.onPrimary),
          ),
          backgroundColor: palette.error,
        ),
      );
    }
  }

  Future<void> _handleDeleteGroup() async {
    final verified = await SecurityVerificationModal.verify(
      context,
      title: 'Authorize Group Deletion',
      subtitle: 'Scan fingerprint or enter PIN to delete group',
    );

    if (!verified || !mounted) return;

    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    Result<void>? deleteResult;
    final ok = await runWithRise(
      context,
      () async {
        deleteResult = await splitProvider.deleteGroup(_group.id);
        return deleteResult is Success;
      },
      message: 'Deleting group',
      showSuccess: false,
    );

    if (!mounted) return;

    final palette = AppPalette.of(context);
    if (ok) {
      if (mounted) {
        // Refresh ExpenseProvider so the personal Expense list and Dashboard sync immediately
        unawaited(Provider.of<ExpenseProvider>(context, listen: false).fetchExpenses());
      }
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Group "${_group.name}" deleted.',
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
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deleteResult?.failureOrNull?.message ?? splitProvider.errorMessage ?? 'Could not delete group',
            style: TextStyle(color: palette.onPrimary),
          ),
          backgroundColor: palette.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(
        top: 14,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: palette.elevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: palette.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),

          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _group.name,
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: palette.text,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: palette.tealSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _group.category,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_group.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _group.description,
                        style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                icon: Icon(Icons.close_rounded, size: 22, color: palette.secondary),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // 1. Group Invite Code Card (Gold rule 5)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: palette.inputFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.goldBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Group Invite Code',
                            style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _group.inviteCode,
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              color: palette.goldText,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        tooltip: 'Copy invite code',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _group.inviteCode));
                          HapticFeedback.lightImpact();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Invite code "${_group.inviteCode}" copied to clipboard!',
                                style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                              ),
                              backgroundColor: palette.card,
                              duration: const Duration(seconds: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: palette.border),
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.copy_rounded,
                          color: palette.primary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Add Roommate / Link Member Form (Complete Web Scenario)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 18,
                            color: palette.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Link Roommate to Group',
                            style: GoogleFonts.outfit(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: palette.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: GoogleFonts.outfit(fontSize: 13, color: palette.text),
                              decoration: const InputDecoration(
                                hintText: 'roommate@gmail.com',
                                prefixIcon: Icon(
                                  Icons.alternate_email_rounded,
                                  size: 16,
                                ),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _isAddingMember ? null : _handleAddMember,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: _isAddingMember
                                ? SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: palette.onPrimary),
                                  )
                                : Text(
                                    'Link',
                                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                          ),
                        ],
                      ),
                      if (_memberError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _memberError!,
                          style: GoogleFonts.outfit(fontSize: 12, color: palette.error),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        'Precaution: Your roommate must already have a registered account with this email to link them.',
                        style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Roommates List Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Roommates & Members (${_group.members.length})',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Members List View
                ListView.separated(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _group.members.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final m = _group.members[idx];
                    final isThisUser = m.userId == widget.currentUserId;
                    final isCreatorMember = m.userId == _group.createdBy;
                    final isAdminRole = isCreatorMember || m.role.toLowerCase() == 'admin';

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: palette.tealSoft,
                            child: Text(
                              m.name.isNotEmpty ? m.name[0].toUpperCase() : 'U',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: palette.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${m.name}${isThisUser ? ' (You)' : ''}',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.text,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (m.email.isNotEmpty)
                                  Text(
                                    m.email,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: palette.secondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isAdminRole ? palette.goldSoft : palette.tealSoft,
                              borderRadius: BorderRadius.circular(6),
                              border: isAdminRole ? Border.all(color: palette.goldBorder) : null,
                            ),
                            child: Text(
                              isCreatorMember ? 'Creator' : m.role,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isAdminRole ? palette.goldText : palette.primary,
                              ),
                            ),
                          ),

                          // Action: Remove Member (if Admin and not creator) or Leave Group (if self and not creator)
                          if (_isCreator && !isThisUser && !isCreatorMember) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              icon: Icon(Icons.delete_outline_rounded, color: palette.error, size: 20),
                              tooltip: 'Remove member',
                              onPressed: () => _handleRemoveMember(m),
                            ),
                          ] else if (!isCreatorMember && isThisUser) ...[
                            const SizedBox(width: 4),
                            TextButton.icon(
                              onPressed: () => _handleRemoveMember(m),
                              icon: Icon(Icons.logout_rounded, size: 14, color: palette.error),
                              label: Text(
                                'Leave',
                                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700, color: palette.error),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                tapTargetSize: MaterialTapTargetSize.padded,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // 4. Delete Group Option (Creator only)
                if (_isCreator)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.error,
                        side: BorderSide(color: palette.error),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(
                        'Delete Living Group',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                      ),
                      onPressed: _handleDeleteGroup,
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
