enum AppRole {
  student,
  teacher,
  orgAdmin,
  superAdmin,
}

extension AppRoleParsing on AppRole {
  static AppRole fromApi(String? value) {
    switch ((value ?? '').toUpperCase()) {
      case 'TEACHER':
        return AppRole.teacher;
      case 'ORG_ADMIN':
        return AppRole.orgAdmin;
      case 'SUPER_ADMIN':
        return AppRole.superAdmin;
      default:
        return AppRole.student;
    }
  }

  String get apiValue {
    switch (this) {
      case AppRole.teacher:
        return 'TEACHER';
      case AppRole.orgAdmin:
        return 'ORG_ADMIN';
      case AppRole.superAdmin:
        return 'SUPER_ADMIN';
      case AppRole.student:
        return 'STUDENT';
    }
  }

  bool get isStaff => this == AppRole.teacher || isAdmin;
  bool get isAdmin => this == AppRole.orgAdmin || this == AppRole.superAdmin;
}

enum ClassroomPermission {
  viewActivity,
  createAnnouncement,
  viewAssignments,
  manageAssignments,
  submitAssignment,
  viewSubmissions,
  gradeSubmissions,
  viewDocuments,
  manageDocuments,
  viewGrades,
  manageGrades,
  viewMembers,
  manageMembers,
  viewResources,
  manageResources,
  viewSettings,
  manageSettings,
}
