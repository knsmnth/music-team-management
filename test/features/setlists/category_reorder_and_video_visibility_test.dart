import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/setlists/domain/providers/setlist_provider.dart';

void main() {
  group('Setlist Category Reordering & Video Card Visibility Tests', () {
    test('Setlist category reordering rearranges categories in state correctly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(setlistProvider('test_setlist').notifier);

      // Verify default initial categories (Fast Praise, Slow Worship)
      final initial = container.read(setlistProvider('test_setlist'));
      expect(initial.categories.length, equals(2));
      expect(initial.categories[0].name, contains('Fast'));
      expect(initial.categories[1].name, contains('Slow'));

      // Add a third category (e.g. Offertory Songs)
      notifier.addCategory('Offertory Songs', icon: '🕊️');

      final withThree = container.read(setlistProvider('test_setlist'));
      expect(withThree.categories.length, equals(3));
      expect(withThree.categories[2].name, equals('Offertory Songs'));

      // Reorder: Move 'Offertory Songs' (index 2) to the top (index 0)
      notifier.reorderCategories(2, 0);

      final reordered = container.read(setlistProvider('test_setlist'));
      expect(reordered.categories[0].name, equals('Offertory Songs'));
      expect(reordered.categories[1].name, contains('Fast'));
      expect(reordered.categories[2].name, contains('Slow'));

      // Reorder back: Move first category (index 0) down to index 1
      notifier.reorderCategories(0, 2);

      final reorderedAgain = container.read(setlistProvider('test_setlist'));
      expect(reorderedAgain.categories[0].name, contains('Fast'));
      expect(reorderedAgain.categories[1].name, equals('Offertory Songs'));
      expect(reorderedAgain.categories[2].name, contains('Slow'));
    });

    test('Empty setlist videoAttachments has length 0 and does not crash', () {
      final setlist = Setlist.initial(eventId: 'test_event');
      expect(setlist.videoAttachments, isEmpty);
    });
  });
}
