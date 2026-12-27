class ParsedTimeResult {
  final int hour;
  final int minute;
  final String matchedText;

  const ParsedTimeResult({
    required this.hour,
    required this.minute,
    required this.matchedText,
  });

  String formatDisplay12H() {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final displayMin = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMin $period';
  }
}

class TimeParser {
  static String normalizeDigits(String text) {
    const arabicIndic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String result = text;
    for (int i = 0; i < arabicIndic.length; i++) {
      result = result.replaceAll(arabicIndic[i], i.toString());
    }
    return result;
  }

  static ParsedTimeResult? parse(String rawText) {
    if (rawText.trim().isEmpty) return null;

    final normalized = normalizeDigits(rawText);

    // Regex 1: 12-hour format with explicit Meridian marker (AM/PM or Arabic equivalent)
    // Matches e.g. "7am", "7 am", "7:30pm", "7:30 PM", "7:30 ص", "9 م", "9:00 مساءً", "8 صباحاً"
    final regex12h = RegExp(
      r'(?:^|\s)(1[0-2]|0?[1-9])(?::([0-5][0-9]))?\s*(am|pm|a\.m\.|p\.m\.|ص|م|مساءً|مساء|صباحاً|صباح)(?:\s|$)',
      caseSensitive: false,
    );

    final match12 = regex12h.firstMatch(normalized);
    if (match12 != null) {
      final rawHour = int.tryParse(match12.group(1) ?? '');
      final rawMinute = int.tryParse(match12.group(2) ?? '0') ?? 0;
      final marker = match12.group(3)?.toLowerCase() ?? '';

      if (rawHour != null && rawHour >= 1 && rawHour <= 12 && rawMinute >= 0 && rawMinute <= 59) {
        bool isPm = marker.contains('p') || marker.contains('م') || marker.contains('مساء');
        bool isAm = marker.contains('a') || marker.contains('ص') || marker.contains('صباح');

        if (isPm || isAm) {
          int hour24 = rawHour;
          if (isPm && rawHour < 12) {
            hour24 += 12;
          } else if (isAm && rawHour == 12) {
            hour24 = 0;
          }

          return ParsedTimeResult(
            hour: hour24,
            minute: rawMinute,
            matchedText: match12.group(0)!.trim(),
          );
        }
      }
    }

    // Regex 2: 24-hour format with explicit colon (HH:MM)
    // Matches e.g. "08:00", "18:30", "23:45", "07:30"
    final regex24h = RegExp(r'(?:^|\s)([0-2]?[0-9]):([0-5][0-9])(?:\s|$)');
    final match24 = regex24h.firstMatch(normalized);

    if (match24 != null) {
      final rawHour = int.tryParse(match24.group(1) ?? '');
      final rawMinute = int.tryParse(match24.group(2) ?? '');

      if (rawHour != null && rawMinute != null && rawHour >= 0 && rawHour <= 23 && rawMinute >= 0 && rawMinute <= 59) {
        return ParsedTimeResult(
          hour: rawHour,
          minute: rawMinute,
          matchedText: match24.group(0)!.trim(),
        );
      }
    }

    return null;
  }
}
