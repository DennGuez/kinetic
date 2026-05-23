class AppProfile {
  final String id;
  final String? displayName;
  final String? avatarUrl;
  final String weightUnit;
  final String membershipLabel;

  const AppProfile({
    required this.id,
    required this.displayName,
    required this.avatarUrl,
    required this.weightUnit,
    required this.membershipLabel,
  });

  String get resolvedName => displayName?.trim().isNotEmpty == true
      ? displayName!.trim()
      : 'Guest User';
}
