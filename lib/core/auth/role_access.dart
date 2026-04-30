import '../../features/auth/models/app_user.dart';

class RoleAccess {
  static bool isAdmin(AppUser user) {
    return user.position.toLowerCase() == 'administrator';
  }

  static bool canAccessUsers(AppUser user) {
    return isAdmin(user);
  }

  static bool canAccessFinancial(AppUser user) {
    return isAdmin(user) ||
        user.department.toLowerCase() == 'financial';
  }

  static bool canAccessButchery(AppUser user) {
    return isAdmin(user) ||
        user.department.toLowerCase() == 'butchery';
  }

  static bool canAccessInDrive(AppUser user) {
    return isAdmin(user) ||
        user.department.toLowerCase() == 'indrive';
  }

  static bool canAccessRealEstate(AppUser user) {
    return isAdmin(user) ||
        user.department.toLowerCase() == 'real estate';
  }

  static bool canAccessCalendar(AppUser user) {
    return isAdmin(user);
  }
}