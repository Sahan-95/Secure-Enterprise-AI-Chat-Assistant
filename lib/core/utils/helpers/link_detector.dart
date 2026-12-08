/// Categorization of a detected link based on its file extension or domain.
enum LinkCategory {
  /// Image files: .jpg, .jpeg, .png, .gif, .webp, .bmp, .svg
  image,

  /// Document files: .pdf, .doc, .docx, .xls, .xlsx, .ppt, .pptx, .txt, .csv
  document,

  /// Video files or video platform links: .mp4, .avi, .mov, .webm, .mkv,
  /// .flv, .wmv, youtube.com, youtu.be, vimeo.com
  video,

  /// Any other URL that doesn't match the above categories.
  web,
}

/// A URL detected inside a text body, together with its position and category.
class DetectedLink {
  const DetectedLink({
    required this.url,
    required this.startIndex,
    required this.endIndex,
    required this.category,
  });

  /// The full URL string (including scheme).
  final String url;

  /// Position of the first character of the URL in the original text.
  final int startIndex;

  /// Position *after* the last character of the URL in the original text.
  final int endIndex;

  /// What kind of resource this link points to.
  final LinkCategory category;

  @override
  String toString() =>
      'DetectedLink(url: $url, start: $startIndex, end: $endIndex, '
      'category: $category)';
}

/// Pure-Dart utility that detects URLs inside arbitrary text and classifies
/// them by resource type.
///
/// The detector is stateless — every call to [detectLinks] is independent.
/// It uses a regex-based approach that covers the most common URL patterns
/// found in chatbot responses.
abstract final class LinkDetector {
  LinkDetector._();

  // ------------------------------------------------------------------
  // URL regex
  // ------------------------------------------------------------------

  /// Matches http://, https://, and bare www. URLs.
  ///
  /// The pattern stops at whitespace, common punctuation that is unlikely
  /// to be part of a URL (e.g. trailing periods, commas, semicolons), and
  /// Markdown link syntax characters.
  static final RegExp _urlRegex = RegExp(
    r'(?:https?://|www\.)[^\s<>"{}|\\^`\[\]]+',
    caseSensitive: false,
  );

  // ------------------------------------------------------------------
  // Extension / domain sets
  // ------------------------------------------------------------------

  static const _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'svg',
  };

  static const _documentExtensions = {
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'csv',
  };

  static const _videoExtensions = {
    'mp4',
    'avi',
    'mov',
    'webm',
    'mkv',
    'flv',
    'wmv',
  };

  static const _videoDomains = {'youtube.com', 'youtu.be', 'vimeo.com'};

  // ------------------------------------------------------------------
  // Public API
  // ------------------------------------------------------------------

  /// Scans [text] for URLs and returns a list of [DetectedLink] objects.
  ///
  /// Links are returned in the order they appear in the text. Overlapping
  /// matches are not possible with the current regex, so no deduplication
  /// is needed.
  static List<DetectedLink> detectLinks(String text) {
    final matches = _urlRegex.allMatches(text);
    final links = <DetectedLink>[];

    for (final match in matches) {
      final rawUrl = match.group(0)!;

      // Strip trailing punctuation that is unlikely to be part of the URL.
      final cleanedUrl = _cleanUrl(rawUrl);

      if (cleanedUrl.isEmpty) continue;

      final category = _categorize(cleanedUrl);

      links.add(
        DetectedLink(
          url: cleanedUrl,
          startIndex: match.start,
          endIndex: match.end,
          category: category,
        ),
      );
    }

    return links;
  }

  /// Returns the [LinkCategory] for a single [url].
  ///
  /// Useful when you already have a URL (e.g. from a tap callback) and
  /// need to decide how to handle it.
  static LinkCategory categorize(String url) => _categorize(url);

  // ------------------------------------------------------------------
  // Internals
  // ------------------------------------------------------------------

  /// Removes trailing punctuation characters that are unlikely to be part
  /// of the URL (periods, commas, semicolons, colons, closing parens, etc.)
  /// but only when they appear at the very end of the matched string.
  static String _cleanUrl(String url) {
    // Characters to strip from the end: . , ; : ) ] } ' "
    const trailingChars = '.,;:)]}\'"';

    var end = url.length;
    while (end > 0 && trailingChars.contains(url[end - 1])) {
      end--;
    }
    return url.substring(0, end);
  }

  /// Determines the category of [url] by inspecting its file extension
  /// first, then its domain.
  static LinkCategory _categorize(String url) {
    final lowerUrl = url.toLowerCase();

    // Check file extension first (highest priority).
    final extension = _extractExtension(lowerUrl);
    if (extension != null) {
      if (_imageExtensions.contains(extension)) return LinkCategory.image;
      if (_documentExtensions.contains(extension)) return LinkCategory.document;
      if (_videoExtensions.contains(extension)) return LinkCategory.video;
    }

    // Check known video domains.
    for (final domain in _videoDomains) {
      if (lowerUrl.contains(domain)) return LinkCategory.video;
    }

    return LinkCategory.web;
  }

  /// Extracts the file extension from the path portion of [url], or `null`
  /// if no recognizable extension is found.
  static String? _extractExtension(String url) {
    try {
      final uri = Uri.parse(url);
      final path = uri.path;

      if (path.isEmpty) return null;

      final lastDot = path.lastIndexOf('.');
      if (lastDot == -1 || lastDot == path.length - 1) return null;

      final ext = path.substring(lastDot + 1).toLowerCase();

      // Only return extensions that look like file extensions (2-5 chars,
      // alphanumeric).
      if (ext.length < 2 || ext.length > 5) return null;
      if (!RegExp(r'^[a-z0-9]+$').hasMatch(ext)) return null;

      return ext;
    } catch (_) {
      return null;
    }
  }
}
