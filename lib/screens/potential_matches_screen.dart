import 'package:flutter/material.dart';

import '../models/item_model.dart';
import '../models/match_model.dart';
import '../services/match_service.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import 'item_details_screen.dart';

const Color primaryBlue = Color(0xFF3157D5);
const Color successGreen = Color(0xFF159B78);

class PotentialMatchesScreen extends StatefulWidget {
  final ItemModel item;

  const PotentialMatchesScreen({
    super.key,
    required this.item,
  });

  @override
  State<PotentialMatchesScreen> createState() =>
      _PotentialMatchesScreenState();
}

class _PotentialMatchesScreenState
    extends State<PotentialMatchesScreen> {
  late Future<List<MatchModel>> _matchesFuture;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  void _loadMatches() {
    _matchesFuture = MatchService.findMatches(widget.item);
  }

  Future<void> _refreshMatches() async {
    setState(_loadMatches);
    await _matchesFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.findItBackground,
      appBar: AppBar(
        backgroundColor: context.findItSurface,
        foregroundColor: context.findItText,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Potential Matches',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: context.findItText,
          ),
        ),
      ),
      body: FutureBuilder<List<MatchModel>>(
        future: _matchesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryBlue,
              ),
            );
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          final matches = snapshot.data ?? [];

          if (matches.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            color: primaryBlue,
            onRefresh: _refreshMatches,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                _buildHeader(matches.length),

                const SizedBox(height: 22),

                ...List.generate(
                  matches.length,
                  (index) => _buildMatchCard(
                    matches[index],
                    index,
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // HEADER

  Widget _buildHeader(int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF3157D5),
            Color(0xFF6384ED),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withValues(alpha: 0.20),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'AI MATCHING',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'We found similar items!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            '$count possible match(es) found for your report.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                'Review similar reports below',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.95),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // MATCH CARD

  Widget _buildMatchCard(MatchModel match, int index) {
    final item = match.item;
    final isLost = item.type.toLowerCase() == 'lost';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + (index * 100)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: context.findItSurface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: context.isFindItDark ? 0.2 : 0.06,
              ),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildItemImage(item),

            Padding(
              padding: const EdgeInsets.all(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            color: context.findItText,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _buildTypeBadge(isLost),
                    ],
                  ),

                  const SizedBox(height: 9),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.findItAccentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.category,
                      style: TextStyle(
                        color: context.findItAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: context.findItTextSoft,
                        size: 19,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          item.location,
                          style: TextStyle(
                            color: context.findItTextSoft,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  _buildSimilarity(match),

                  const SizedBox(height: 20),

                  _buildReasons(match),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 49,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ItemDetailsScreen(
                              item: item,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 19,
                      ),
                      label: const Text(
                        'View Item Details',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ITEM IMAGE

  Widget _buildItemImage(ItemModel item) {
    if (item.imageUrl == null || item.imageUrl!.isEmpty) {
      return _imagePlaceholder();
    }

    return FutureBuilder<String>(
      future: ImageUploadService.getImageUrl(item.imageUrl!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _imagePlaceholder(
            loading: true,
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _imagePlaceholder();
        }

        return Image.network(
          snapshot.data!,
          height: 190,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _imagePlaceholder();
          },
        );
      },
    );
  }

  Widget _imagePlaceholder({bool loading = false}) {
    return Container(
      height: 190,
      width: double.infinity,
      color: context.findItSurfaceSoft,
      child: Center(
        child: loading
            ? const CircularProgressIndicator(
                color: primaryBlue,
              )
            : Icon(
                Icons.image_not_supported_outlined,
                size: 55,
                color: context.findItTextSoft,
              ),
      ),
    );
  }

  // LOST / FOUND BADGE

  Widget _buildTypeBadge(bool isLost) {
    final color = isLost
        ? Colors.deepOrange
        : successGreen;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isLost ? 'LOST' : 'FOUND',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  // SIMILARITY SCORE

  Widget _buildSimilarity(MatchModel match) {
    final percentage = match.percentage.clamp(0, 100);
    final score = (match.score / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.findItSurfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.findItBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    color: primaryBlue,
                    size: 19,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Similarity Score',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: context.findItText,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Text(
                '$percentage%',
                style: TextStyle(
                  color: successGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: score),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 9,
                backgroundColor: context.findItBorder,
                color: successGreen,
                borderRadius: BorderRadius.circular(20),
              );
            },
          ),

          const SizedBox(height: 8),

          Text(
            'Based on the available matching information',
            style: TextStyle(
              color: context.findItTextSoft,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // MATCH REASONS

  Widget _buildReasons(MatchModel match) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.lightbulb_outline,
              color: Color(0xFFE6A126),
              size: 20,
            ),
            SizedBox(width: 8),
            Text(
              'Why this item matched',
              style: TextStyle(
                color: context.findItText,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        ...match.reasons.map(
          (reason) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: successGreen,
                  size: 17,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    reason,
                    style: TextStyle(
                      color: context.findItTextSoft,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // EMPTY STATE

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: primaryBlue,
      onRefresh: _refreshMatches,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(25),
        children: [
          const SizedBox(height: 100),

          Container(
            height: 120,
            width: 120,
            decoration: BoxDecoration(
              color: context.findItAccentSoft,
              borderRadius: BorderRadius.circular(35),
            ),
            child: const Icon(
              Icons.search_off_rounded,
              color: primaryBlue,
              size: 65,
            ),
          ),

          const SizedBox(height: 25),

          Center(
            child: Text(
              'No Matches Yet',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Center(
            child: Text(
              'We could not find similar reports right now.\n'
              'New matching reports may appear later.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.findItTextSoft,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ),

          const SizedBox(height: 25),

          Center(
            child: OutlinedButton.icon(
              onPressed: _refreshMatches,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Matches'),
            ),
          ),
        ],
      ),
    );
  }

  // ERROR STATE

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: Colors.redAccent,
              size: 65,
            ),

            const SizedBox(height: 18),

            Text(
              'Unable to Find Matches',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              'Something went wrong while loading potential matches.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.findItTextSoft,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: () {
                setState(_loadMatches);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
