class DeJavuProfile {
  const DeJavuProfile({required this.uid, required this.username, required this.displayName,
    this.photoUrl, this.bio = '', this.createdAt, this.updatedAt});
  final String uid, username, displayName;
  final String? photoUrl;
  final String bio;
  final DateTime? createdAt, updatedAt;

  static String normalizeUsername(String input) => input.trim().toLowerCase();
  static bool usernameIsValid(String input) {
    final normalized = normalizeUsername(input);
    return RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(normalized);
  }
  static bool displayNameIsValid(String input) => input.trim().length >= 1 && input.trim().length <= 60;
  static bool validUsername(String input) => usernameIsValid(input);
  static bool validDisplayName(String input) => displayNameIsValid(input);
}
