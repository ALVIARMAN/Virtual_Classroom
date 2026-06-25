import 'package:flutter/material.dart';

import '../../models/user.dart';
import 'classroom_role.dart';
import 'permission_service.dart';

class RoleGuard extends StatelessWidget {
  const RoleGuard({
    super.key,
    required this.user,
    required this.permission,
    required this.child,
    this.fallback,
    this.permissionService = const PermissionService(),
  });

  final User? user;
  final ClassroomPermission permission;
  final Widget child;
  final Widget? fallback;
  final PermissionService permissionService;

  @override
  Widget build(BuildContext context) {
    if (permissionService.can(user, permission)) {
      return child;
    }
    return fallback ?? const SizedBox.shrink();
  }
}

class RoleGuardAny extends StatelessWidget {
  const RoleGuardAny({
    super.key,
    required this.user,
    required this.permissions,
    required this.child,
    this.fallback,
    this.permissionService = const PermissionService(),
  });

  final User? user;
  final List<ClassroomPermission> permissions;
  final Widget child;
  final Widget? fallback;
  final PermissionService permissionService;

  @override
  Widget build(BuildContext context) {
    final allowed = permissions.any((p) => permissionService.can(user, p));
    if (allowed) return child;
    return fallback ?? const SizedBox.shrink();
  }
}
