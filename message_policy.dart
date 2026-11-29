import '../models/message.dart';

/// Client-side checks improve UX; the same limits MUST be enforced by backend rules.
class MessagePolicy {
  static const maxTextChars = 4000;
  static const maxCaptionChars = 1000;
  static bool canSendText(String text) => text.trim().isNotEmpty && text.length <= maxTextChars;
  static bool canEdit(DeJavuMessage message, String currentUid, DateTime now,
      {Duration editWindow = const Duration(minutes: 15)}) =>
      message.senderId == currentUid && !message.isDeleted && now.difference(message.createdAt) <= editWindow;
  static bool canDelete(DeJavuMessage message, String currentUid) =>
      message.senderId == currentUid && !message.isDeleted;
}
