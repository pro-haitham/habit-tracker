import 'package:flutter_test/flutter_test.dart';
import 'package:habittracker/utils/time_parser.dart';

void main() {
  group('TimeParser Tests', () {
    test('Normalizes Arabic-Indic digits correctly', () {
      expect(TimeParser.normalizeDigits('٧:٣٠ ص'), '7:30 ص');
      expect(TimeParser.normalizeDigits('٩:٠٠ مساءً'), '9:00 مساءً');
    });

    test('Parses English 12-hour formats', () {
      final res1 = TimeParser.parse('Read 7am book');
      expect(res1, isNotNull);
      expect(res1!.hour, 7);
      expect(res1.minute, 0);

      final res2 = TimeParser.parse('Study at 7:30 PM tonight');
      expect(res2, isNotNull);
      expect(res2!.hour, 19);
      expect(res2.minute, 30);
      expect(res2.formatDisplay12H(), '7:30 PM');
    });

    test('Parses English 24-hour formats', () {
      final res1 = TimeParser.parse('Meeting at 08:00');
      expect(res1, isNotNull);
      expect(res1!.hour, 8);
      expect(res1.minute, 0);

      final res2 = TimeParser.parse('Workout 18:30 daily');
      expect(res2, isNotNull);
      expect(res2!.hour, 18);
      expect(res2.minute, 30);
    });

    test('Parses Arabic time formats with Arabic-Indic digits', () {
      final res1 = TimeParser.parse('رياضة ٧:٣٠ ص');
      expect(res1, isNotNull);
      expect(res1!.hour, 7);
      expect(res1.minute, 30);

      final res2 = TimeParser.parse('مذاكرة ٩ م');
      expect(res2, isNotNull);
      expect(res2!.hour, 21);
      expect(res2.minute, 0);

      final res3 = TimeParser.parse('قراءة ٨ صباحاً');
      expect(res3, isNotNull);
      expect(res3!.hour, 8);
      expect(res3.minute, 0);
    });

    test('Strict validation: Rejects non-time numbers', () {
      expect(TimeParser.parse('Read 20 pages'), isNull);
      expect(TimeParser.parse('Push-ups 50'), isNull);
      expect(TimeParser.parse('Drink 2L water'), isNull);
      expect(TimeParser.parse('Walk 10000 steps'), isNull);
    });

    test('Rejects invalid hour and minute bounds', () {
      expect(TimeParser.parse('25:00'), isNull);
      expect(TimeParser.parse('12:60 PM'), isNull);
    });
  });
}
