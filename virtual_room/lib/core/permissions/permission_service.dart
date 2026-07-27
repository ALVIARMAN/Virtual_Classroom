import '../../models/user.dart';
import 'classroom_role.dart';

class PermissionService {
  const PermissionService();

  AppRole resolveRole(User? user) => AppRoleParsing.fromApi(user?.role);

  bool isTeacher(User? user) => resolveRole(user).isStaff;

  bool isAdmin(User? user) => resolveRole(user).isAdmin;

  bool can(User? user, ClassroomPermission permission) {
    final role = resolveRole(user);
    switch (permission) {
      case ClassroomPermission.viewActivity:
      case ClassroomPermission.viewAssignments:
      case ClassroomPermission.viewDocuments:
      case ClassroomPermission.viewGrades:
      case ClassroomPermission.viewMembers:
      case ClassroomPermission.viewResources:
        return true;
      case ClassroomPermission.createAnnouncement:
        return true; // Staff and Students can now post
      case ClassroomPermission.manageAssignments:
      case ClassroomPermission.viewSubmissions:
      case ClassroomPermission.gradeSubmissions:
      case ClassroomPermission.manageDocuments:
      case ClassroomPermission.manageGrades:
      case ClassroomPermission.manageMembers:
      case ClassroomPermission.manageResources:
      case ClassroomPermission.viewSettings:
      case ClassroomPermission.manageSettings:
        return role.isStaff;
      case ClassroomPermission.submitAssignment:
        return role == AppRole.student;
    }
  }

  List<ClassroomPermission> permissionsFor(User? user) {
    return ClassroomPermission.values.where((p) => can(user, p)).toList();
  }
}
