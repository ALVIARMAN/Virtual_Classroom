enum DocumentCategory {
  lectureNotes('Lecture Notes', 'LECTURE_NOTES'),
  assignments('Assignments', 'ASSIGNMENTS'),
  resources('Resources', 'RESOURCES'),
  syllabus('Syllabus', 'SYLLABUS'),
  pastPapers('Past Papers', 'PAST_PAPERS');

  const DocumentCategory(this.label, this.apiValue);
  final String label;
  final String apiValue;

  static DocumentCategory? fromApi(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final c in DocumentCategory.values) {
      if (c.apiValue == value.toUpperCase()) return c;
    }
    return null;
  }
}
