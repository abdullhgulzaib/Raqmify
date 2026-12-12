import '../core/utils/id_extractor.dart';

class SplitMemberShare {
  final String userId;
  final String name;
  final String email;
  final double amount;
  final double paidAmount;
  final double percentage;
  final String status; // Unpaid, PartiallyPaid, UnderReview, Verified, Settled, Paid
  final String? proofTid;
  final String? proofImageUrl;
  final String? paymentMethod;

  SplitMemberShare({
    required this.userId,
    required this.name,
    this.email = '',
    required this.amount,
    this.paidAmount = 0.0,
    this.percentage = 0.0,
    this.status = 'Unpaid',
    this.proofTid,
    this.proofImageUrl,
    this.paymentMethod,
  });

  double get remainingAmount =>
      (amount - paidAmount) > 0 ? (amount - paidAmount) : 0.0;

  bool get isPartiallyPaid => status == 'PartiallyPaid' || paidAmount > 0;

  SplitMemberShare copyWith({
    String? userId,
    String? name,
    String? email,
    double? amount,
    double? paidAmount,
    double? percentage,
    String? status,
    String? proofTid,
    String? proofImageUrl,
    String? paymentMethod,
  }) {
    return SplitMemberShare(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      percentage: percentage ?? this.percentage,
      status: status ?? this.status,
      proofTid: proofTid ?? this.proofTid,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }

  factory SplitMemberShare.fromJson(Map<String, dynamic> json) {
    final proof = json['proof'] as Map<String, dynamic>?;

    String resolvedUserId = extractId(json['userId']);
    if (resolvedUserId.isEmpty) {
      resolvedUserId = extractId(json['user']);
    }

    return SplitMemberShare(
      userId: resolvedUserId,
      name: json['name'] ?? (json['user'] is Map ? json['user']['name'] ?? '' : ''),
      email: json['email'] ?? (json['user'] is Map ? json['user']['email'] ?? '' : ''),
      amount: (json['amount'] is num) ? (json['amount'] as num).toDouble() : 0.0,
      paidAmount: (json['paidAmount'] is num) ? (json['paidAmount'] as num).toDouble() : 0.0,
      percentage: (json['percentage'] is num) ? (json['percentage'] as num).toDouble() : 0.0,
      status: json['status'] ?? 'Unpaid',
      proofTid: proof?['transactionId'] ?? proof?['tid'] ?? json['proofTid'],
      proofImageUrl: proof?['imageUrl'] ?? proof?['receiptUrl'] ?? json['proofImageUrl'],
      paymentMethod: proof?['paymentMethod'] ?? json['paymentMethod'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': userId,
      'userId': userId,
      'name': name,
      'email': email,
      'amount': amount,
      'paidAmount': paidAmount,
      'percentage': percentage,
      'status': status,
      'proof': {
        'transactionId': proofTid,
        'imageUrl': proofImageUrl,
        'paymentMethod': paymentMethod,
      },
      'proofTid': proofTid,
      'proofImageUrl': proofImageUrl,
      'paymentMethod': paymentMethod,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SplitMemberShare &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          amount == other.amount &&
          paidAmount == other.paidAmount &&
          status == other.status &&
          proofTid == other.proofTid &&
          proofImageUrl == other.proofImageUrl;

  @override
  int get hashCode =>
      userId.hashCode ^
      amount.hashCode ^
      paidAmount.hashCode ^
      status.hashCode ^
      proofTid.hashCode ^
      proofImageUrl.hashCode;
}

class SplitExpenseModel {
  final String id;
  final String title;
  final double totalAmount;
  final String category;
  final String paidByUserId;
  final String paidByName;
  final String? groupId;
  final String groupName;
  final String splitType; // Equal, Percentage, Custom
  final DateTime date;
  final String notes;
  final bool isFullySettled;
  final List<SplitMemberShare> splits;

  SplitExpenseModel({
    required this.id,
    required this.title,
    required this.totalAmount,
    this.category = 'Food',
    required this.paidByUserId,
    required this.paidByName,
    this.groupId,
    this.groupName = '',
    this.splitType = 'Equal',
    required this.date,
    this.notes = '',
    this.isFullySettled = false,
    required this.splits,
  });

  /// True only when [userId] is the creator / payer of this shared expense.
  bool isCreatedBy(String userId) =>
      userId.isNotEmpty && paidByUserId == userId;

  /// True if any non-payer share has payment activity (Verified, UnderReview,
  /// PartiallyPaid, or paidAmount > 0), preventing deletion.
  bool get hasPayments {
    const blockedStatuses = {'Verified', 'UnderReview', 'PartiallyPaid'};
    return splits.any((s) {
      if (s.userId == paidByUserId) return false;
      return blockedStatuses.contains(s.status) || s.paidAmount > 0;
    });
  }

  SplitExpenseModel copyWith({
    String? id,
    String? title,
    double? totalAmount,
    String? category,
    String? paidByUserId,
    String? paidByName,
    String? groupId,
    String? groupName,
    String? splitType,
    DateTime? date,
    String? notes,
    bool? isFullySettled,
    List<SplitMemberShare>? splits,
  }) {
    return SplitExpenseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      totalAmount: totalAmount ?? this.totalAmount,
      category: category ?? this.category,
      paidByUserId: paidByUserId ?? this.paidByUserId,
      paidByName: paidByName ?? this.paidByName,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      splitType: splitType ?? this.splitType,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      isFullySettled: isFullySettled ?? this.isFullySettled,
      splits: splits ?? this.splits,
    );
  }

  factory SplitExpenseModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data = (json['expense'] is Map<String, dynamic>)
        ? json['expense'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic> && json['_id'] == null && json['id'] == null
            ? json['data'] as Map<String, dynamic>
            : json);

    var rawSplits = (data['splits'] ?? data['participants']) as List<dynamic>? ?? [];
    List<SplitMemberShare> parsedSplits = rawSplits
        .map((s) => SplitMemberShare.fromJson(s as Map<String, dynamic>))
        .toList();

    DateTime parsedDate;
    try {
      parsedDate = data['date'] != null ? DateTime.parse(data['date']) : DateTime.now();
    } catch (_) {
      parsedDate = DateTime.now();
    }

    String uid = extractId(data['paidByUserId']);
    if (uid.isEmpty) {
      uid = extractId(data['paidBy']);
    }

    String gid = extractId(data['groupId']);

    return SplitExpenseModel(
      id: extractId(data['_id']).isNotEmpty ? extractId(data['_id']) : extractId(data['id']),
      title: data['title'] ?? 'Shared Expense',
      totalAmount: (data['totalAmount'] is num) ? (data['totalAmount'] as num).toDouble() : 0.0,
      category: data['category'] ?? 'Food',
      paidByUserId: uid,
      paidByName: data['paidByName'] ?? (data['paidBy'] is Map ? data['paidBy']['name'] ?? '' : ''),
      groupId: gid.isNotEmpty ? gid : null,
      groupName: data['groupName'] ?? (data['groupId'] is Map ? data['groupId']['name'] ?? '' : ''),
      splitType: data['splitType'] ?? 'Equal',
      date: parsedDate,
      notes: data['notes'] ?? '',
      isFullySettled: data['isFullySettled'] ?? false,
      splits: parsedSplits,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      '_id': id,
      'title': title,
      'totalAmount': totalAmount,
      'category': category,
      'paidBy': paidByUserId,
      'paidByUserId': paidByUserId,
      'paidByName': paidByName,
      'groupId': groupId,
      'groupName': groupName,
      'splitType': splitType,
      'date': date.toIso8601String(),
      'notes': notes,
      'isFullySettled': isFullySettled,
      'splits': splits.map((s) => s.toJson()).toList(),
      'participants': splits.map((s) => s.toJson()).toList(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SplitExpenseModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
