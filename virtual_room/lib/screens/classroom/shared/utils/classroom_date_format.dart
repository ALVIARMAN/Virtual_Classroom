import 'package:intl/intl.dart';

String formatClassroomDate(DateTime? date) {
  if (date == null) return 'No date';
  return DateFormat('MMM d, y h:mm a').format(date.toLocal());
}
