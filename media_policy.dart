/// Central media upload limits. Compression and streaming uploads are future work.
class MediaPolicy {
  static const int maxImageBytes = 12 * 1024 * 1024; // 12 MiB
  static const int maxVideoBytes = 40 * 1024 * 1024; // 40 MiB
  static const int maxAudioBytes = 20 * 1024 * 1024; // 20 MiB
  static const int maxFileBytes = 20 * 1024 * 1024; // 20 MiB

  static int maxFor(String contentType) {
    if (contentType.startsWith('image/')) return maxImageBytes;
    if (contentType.startsWith('video/')) return maxVideoBytes;
    if (contentType.startsWith('audio/')) return maxAudioBytes;
    return maxFileBytes;
  }

  static bool allowedType(String contentType) {
    if (contentType.startsWith('image/')) return contentType != 'image/svg+xml';
    if (contentType.startsWith('video/')) return contentType == 'video/mp4' || contentType == 'video/webm';
    if (contentType.startsWith('audio/')) return contentType == 'audio/mpeg' || contentType == 'audio/mp4' || contentType == 'audio/aac' || contentType == 'audio/ogg' || contentType == 'audio/wav' || contentType == 'audio/webm';
    return contentType == 'application/pdf' || contentType == 'text/plain' || contentType == 'application/zip' || contentType == 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' || contentType == 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  }
}
