import 'package:flutter/material.dart';

class ActivityStyles {
  // Notification/Activity Types
  static const String typeAssignment = 'ASSIGNMENT';
  static const String typeAnnouncement = 'ANNOUNCEMENT';
  static const String typeMessage = 'MESSAGE';
  static const String typeEnrollment = 'ENROLLMENT';
  static const String typeGrade = 'GRADE';
  static const String typeSystem = 'SYSTEM';

  static Color getTypeColor(String type, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    switch (type.toUpperCase()) {
      case typeAssignment:
        return isDark ? Colors.blue.shade300 : Colors.blue.shade700;
      case typeAnnouncement:
        return isDark ? Colors.purple.shade300 : Colors.purple.shade700;
      case typeMessage:
        return isDark ? Colors.green.shade300 : Colors.green.shade700;
      case typeEnrollment:
        return isDark ? Colors.orange.shade300 : Colors.orange.shade700;
      case typeGrade:
        return isDark ? Colors.teal.shade300 : Colors.teal.shade700;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  static IconData getTypeIcon(String type) {
    switch (type.toUpperCase()) {
      case typeAssignment:
        return Icons.assignment_outlined;
      case typeAnnouncement:
        return Icons.campaign_outlined;
      case typeMessage:
        return Icons.chat_bubble_outline;
      case typeEnrollment:
        return Icons.person_add_outlined;
      case typeGrade:
        return Icons.grade_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  static TextStyle getTitleStyle(BuildContext context, {bool isRead = true}) {
    return Theme.of(context).textTheme.titleSmall!.copyWith(
          fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
          color: isRead 
              ? Theme.of(context).colorScheme.onSurface 
              : Theme.of(context).colorScheme.primary,
        );
  }

  static TextStyle getBodyStyle(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall!.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );
  }

  static TextStyle getDateStyle(BuildContext context) {
    return Theme.of(context).textTheme.labelSmall!.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        );
  }
}
