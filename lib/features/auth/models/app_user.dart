class AppUser {
  final String id;
  final String username;
  final String department;
  final String position;
  final int exp;

  const AppUser({
    required this.id,
    required this.username,
    required this.department,
    required this.position,
    required this.exp,
  });

  factory AppUser.fromJwtClaims(Map<String, dynamic> claims) {
    return AppUser(
      id: claims[
      'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier']
          ?.toString() ??
          '',
      username:
      claims['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name']
          ?.toString() ??
          '',
      department: claims['Department']?.toString() ?? '',
      position: claims['Position']?.toString() ?? '',
      exp: int.tryParse(claims['exp']?.toString() ?? '0') ?? 0,
    );
  }

  bool get isAdministrator => position.toLowerCase() == 'administrator';
}