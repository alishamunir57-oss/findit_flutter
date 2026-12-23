

import '../models/item_model.dart';
import '../models/match_model.dart';
import 'item_service.dart';

class MatchService {
  static Future<List<MatchModel>> findMatches(
    ItemModel targetItem,
  ) async {
    final allItems = await ItemService.getAllItems();

    final targetType = targetItem.type.toLowerCase().trim();

    if (targetType != 'lost' && targetType != 'found') {
      return [];
    }

    final oppositeType =
        targetType == 'lost' ? 'found' : 'lost';

    final List<MatchModel> matches = [];

    for (final candidate in allItems) {
      // Do not match an item with itself.
      if (candidate.id == targetItem.id) {
        continue;
      }

      // Do not show the current user's own report.
      if (candidate.userId == targetItem.userId) {
        continue;
      }

      // Only compare Lost with Found.
      if (candidate.type.toLowerCase().trim() !=
          oppositeType) {
        continue;
      }

      final reasons = <String>[];
      double score = 0;

      // 1. Compare categories (40 points).
      if (_normalize(candidate.category) ==
          _normalize(targetItem.category)) {
        score += 40;
        reasons.add('Same category');
      }

      // 2. Compare item titles (40 points).
      final titleScore = _compareText(
        targetItem.title,
        candidate.title,
      );

      score += titleScore * 40 / 100;

      if (titleScore >= 50) {
        reasons.add('Similar item name');
      }

      // 3. Compare locations (20 points).
      if (_normalize(targetItem.location) ==
              _normalize(candidate.location) &&
          _normalize(targetItem.location).isNotEmpty) {
        score += 20;
        reasons.add('Same location');
      }

      // Only show reasonably relevant matches.
      if (score >= 30) {
        matches.add(
          MatchModel(
            item: candidate,
            score: score,
            reasons: reasons,
          ),
        );
      }
    }

    // Highest similarity first.
    matches.sort(
      (a, b) => b.score.compareTo(a.score),
    );

    return matches;
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static double _compareText(
    String first,
    String second,
  ) {
    final firstWords = _normalize(first)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toSet();

    final secondWords = _normalize(second)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toSet();

    if (firstWords.isEmpty || secondWords.isEmpty) {
      return 0;
    }

    final commonWords =
        firstWords.intersection(secondWords);

    final totalWords =
        firstWords.union(secondWords);

    return (commonWords.length / totalWords.length) * 100;
  }
}
