import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';

void main() {
  group('Setlist & Event Title Auto-Sync Tests', () {
    test('Setlist.initial with empty eventTitle has empty title so placeholder hint shows', () {
      final setlist = Setlist.initial(eventId: 'new_setlist');
      expect(setlist.title, isEmpty);
    });

    test('Setlist.initial with eventTitle automatically sets formatted title', () {
      final setlist = Setlist.initial(
        eventId: 'event_youth_night',
        eventTitle: 'Youth Night Worship',
      );
      expect(setlist.title, equals('Youth Night Worship Song List'));
    });
  });
}
