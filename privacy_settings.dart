enum VisibilityChoice { everyone, contacts, nobody }
class DeJavuPrivacySettings {
  const DeJavuPrivacySettings({this.lastSeen = VisibilityChoice.contacts,
    this.readReceipts = true, this.typingIndicators = true,
    this.momentsAudience = VisibilityChoice.contacts, this.allowGroupInvites = VisibilityChoice.contacts});
  final VisibilityChoice lastSeen, momentsAudience, allowGroupInvites;
  final bool readReceipts, typingIndicators;
  Map<String,Object> toMap() => {'lastSeen': lastSeen.name, 'readReceipts': readReceipts,
    'typingIndicators': typingIndicators, 'momentsAudience': momentsAudience.name,
    'allowGroupInvites': allowGroupInvites.name};

  factory DeJavuPrivacySettings.fromMap(Map<String, dynamic> map) {
    VisibilityChoice parse(String key, VisibilityChoice fallback) {
      final raw = map[key];
      for (final v in VisibilityChoice.values) { if (v.name == raw) return v; }
      return fallback;
    }
    return DeJavuPrivacySettings(
      lastSeen: parse('lastSeen', VisibilityChoice.contacts),
      readReceipts: map['readReceipts'] is bool ? map['readReceipts'] as bool : true,
      typingIndicators: map['typingIndicators'] is bool ? map['typingIndicators'] as bool : true,
      momentsAudience: parse('momentsAudience', VisibilityChoice.contacts),
      allowGroupInvites: parse('allowGroupInvites', VisibilityChoice.contacts),
    );
  }
}
