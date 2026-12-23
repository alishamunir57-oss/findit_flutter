
import 'item_model.dart';

class MatchModel {
  final ItemModel item;
  final double score;
  final List<String> reasons;

  MatchModel({
    required this.item,
    required this.score,
    required this.reasons,
  });

  int get percentage => score.round();
}
