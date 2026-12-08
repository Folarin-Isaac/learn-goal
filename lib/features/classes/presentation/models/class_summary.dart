import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lengoal/features/classes/domain/entities/class_discount.dart';
import 'package:lengoal/features/classes/domain/entities/lengoal_class.dart';

class ClassSummary {
  const new({
    required this.id,
    required this.title,
    required this.instructor,
    required this.dateRange,
    required this.progress,
    required this.thumbnailColor,
    this.sessionCount = 0,
    this.imageUrl,
    this.coverPattern = ClassCoverPattern.blue,
    this.coverPhotoUrl,
    this.alignImageTop = false,
    this.priceLabel,
    this.originalPriceLabel,
    this.discount,
    this.isFavorite = false,
    this.isSubscribed = false,
  });

  factory fromClass(
    LengoalClass lengoalClass, {
    bool isFavorite = false,
    bool landingCover = false,
  }) {
    final discounted =
        !lengoalClass.isFree &&
        lengoalClass.discountPrice != null &&
        lengoalClass.discountPrice! < lengoalClass.price;
    final colorKey = _nonEmpty(lengoalClass.bgColorKey);
    final educatorPhoto = _nonEmpty(lengoalClass.educatorImageUrl);
    final classImage = _nonEmpty(lengoalClass.avatar);
    final webUsesPattern = landingCover
        ? lengoalClass.useEducatorAsCoverImage
        : colorKey != null || educatorPhoto != null;
    final usesPattern =
        webUsesPattern && (educatorPhoto != null || classImage == null);
    return ClassSummary(
      id: lengoalClass.id,
      title: lengoalClass.cohortName,
      instructor: lengoalClass.educatorName,
      dateRange: formatClassDateRange(
        lengoalClass.startDate,
        lengoalClass.endDate,
      ),
      progress: classProgress(lengoalClass),
      sessionCount: lengoalClass.sessions.length,
      thumbnailColor: classThumbnailColor(lengoalClass.bgColorKey),
      imageUrl: usesPattern ? null : classImage,
      coverPattern: ClassCoverPattern.fromKey(colorKey),
      coverPhotoUrl: educatorPhoto,
      alignImageTop: !landingCover,
      priceLabel: lengoalClass.isFree
          ? null
          : formatNaira(lengoalClass.effectivePrice),
      originalPriceLabel: discounted ? formatNaira(lengoalClass.price) : null,
      discount: discounted ? lengoalClass.discount : null,
      isFavorite: isFavorite,
      isSubscribed: lengoalClass.isSubscribed,
    );
  }

  final String id;
  final String title;
  final String instructor;
  final String dateRange;
  final double progress;
  final int sessionCount;
  final Color thumbnailColor;
  final String? imageUrl;
  final ClassCoverPattern coverPattern;
  final String? coverPhotoUrl;
  final bool alignImageTop;

  final String? priceLabel;
  final String? originalPriceLabel;
  final ClassDiscount? discount;
  final bool isFavorite;
  final bool isSubscribed;
}

String formatNaira(double amount) {
  return NumberFormat.currency(
    symbol: '₦',
    decimalDigits: amount == amount.roundToDouble() ? 0 : 2,
  ).format(amount);
}

String formatClassDateRange(DateTime? start, DateTime? end) {
  if (start == null) return '';
  final full = DateFormat('MMM d, y');
  if (end == null || DateUtils.isSameDay(start, end)) {
    return full.format(start);
  }
  final startFormat = start.year == end.year ? DateFormat('MMM d') : full;
  return '${startFormat.format(start)} - ${full.format(end)}';
}

double classProgress(LengoalClass lengoalClass, {DateTime? now}) {
  final sessions = lengoalClass.sessions;
  if (sessions.isEmpty) return 0;
  final current = now ?? DateTime.now();
  final done = sessions.where((s) => !s.endDate.isAfter(current)).length;
  return done / sessions.length;
}

const _classColors = <String, Color>{
  'green': Color(0xFF0E8C43),
  'blue': Color(0xFF004DE6),
  'red': Color(0xFFD92D20),
  'yellow': Color(0xFFF5B400),
  'orange': Color(0xFFF79009),
  'purple': Color(0xFF7A5AF8),
  'pink': Color(0xFFEE46BC),
  'teal': Color(0xFF15B79E),
  'brown': Color(0xFF4A3B2A),
};

Color classThumbnailColor(String? key) {
  return _classColors[key?.toLowerCase()] ?? const Color(0xFFD9D9D9);
}

enum ClassCoverPattern {
  blue,
  green,
  pink,
  yellow;

  static ClassCoverPattern fromKey(String? key) {
    final name = key?.toLowerCase();
    return values.where((p) => p.name == name).firstOrNull ?? blue;
  }
}

String? _nonEmpty(String? value) =>
    value == null || value.trim().isEmpty ? null : value;
