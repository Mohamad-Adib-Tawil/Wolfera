// Stub for permission_handler on web — all calls are no-ops.
class Permission {
  static const Permission notification = Permission._();
  const Permission._();
  Future<PermissionStatus> request() async => PermissionStatus.granted;
}

class PermissionStatus {
  static const PermissionStatus granted = PermissionStatus._();
  const PermissionStatus._();
}
