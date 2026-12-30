
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/item_model.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import '../widgets/claim_communication_actions.dart';
import 'potential_matches_screen.dart';
import 'claim_item_screen.dart';

class ItemDetailsScreen extends StatelessWidget {
  final ItemModel item;

  const ItemDetailsScreen({
    super.key,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final currentUserId =
        Supabase.instance.client.auth.currentUser?.id;

    final isLost = item.type.trim().toLowerCase() == 'lost';
    final isMyItem = currentUserId == item.userId;

    debugPrint('========== ITEM DETAILS ==========');
    debugPrint('Item ID: ${item.id}');
    debugPrint('Title: ${item.title}');
    debugPrint('Type: ${item.type}');
    debugPrint('Status: ${item.status}');
    debugPrint('Current User: $currentUserId');
    debugPrint('Item Owner: ${item.userId}');
    debugPrint('Is Lost: $isLost');
    debugPrint('Is My Item: $isMyItem');
    debugPrint('==================================');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Item Details'),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ITEM IMAGE

            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                height: 260,
                width: double.infinity,

                child: item.imageUrl == null ||
                        item.imageUrl!.isEmpty
                    ? Container(
                        color: context.findItSurfaceSoft,
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 70,
                          color: context.findItTextSoft,
                        ),
                      )
                    : FutureBuilder<String>(
                        future: ImageUploadService.getImageUrl(
                          item.imageUrl!,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (snapshot.hasError ||
                              !snapshot.hasData) {
                            return Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 60,
                                color: context.findItTextSoft,
                              ),
                            );
                          }

                          return Image.network(
                            snapshot.data!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, error, stackTrace) {
                              return const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 60,
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),

            const SizedBox(height: 22),

            // TITLE AND TYPE

            Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: GoogleFonts.nunito(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: context.findItText,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isLost
                        ? (context.isFindItDark
                              ? const Color(0xFF3A211D)
                              : const Color(0xFFFFE5D1))
                        : (context.isFindItDark
                              ? const Color(0xFF12352C)
                              : const Color(0xFFD8F6E7)),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    isLost ? 'LOST' : 'FOUND',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      color: isLost
                          ? (context.isFindItDark
                                ? const Color(0xFFFFA27F)
                                : Colors.deepOrange)
                          : (context.isFindItDark
                                ? const Color(0xFF7FE0B5)
                                : const Color(0xFF16845F)),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ITEM INFORMATION

            _detailRow(
              context,
              Icons.category_outlined,
              'Category',
              item.category,
            ),

            _detailRow(
              context,
              Icons.location_on_outlined,
              'Location',
              item.location,
            ),

            _detailRow(
              context,
              Icons.calendar_today_outlined,
              'Date',
              '${item.itemDate.day}/'
              '${item.itemDate.month}/'
              '${item.itemDate.year}',
            ),

            _detailRow(
              context,
              Icons.info_outline,
              'Status',
              item.status,
            ),

            const SizedBox(height: 15),

            // DESCRIPTION

            Text(
              'Description',
              style: GoogleFonts.nunito(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: context.findItText,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.findItSurface.withValues(
                  alpha: context.isFindItDark ? 0.98 : 0.92,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                item.description.isEmpty
                    ? 'No description provided.'
                    : item.description,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  height: 1.6,
                  color: context.findItTextSoft,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // POTENTIAL MATCHES

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PotentialMatchesScreen(
                        item: item,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Find Potential Matches'),
              ),
            ),

            const SizedBox(height: 15),

            // CLAIM ITEM - TEMPORARY TEST
            // Condition intentionally removed.

            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: () {
                  if (item.id == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Cannot claim: Item ID is missing.',
                        ),
                      ),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ClaimItemScreen(
                        item: item,
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.verified_user_outlined,
                ),
                label: const Text('Claim This Item'),
                style: FilledButton.styleFrom(
                  backgroundColor: context.isFindItDark
                      ? const Color(0xFF168F70)
                      : const Color(0xFF159B78),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            if (item.id != null) ...[
              const SizedBox(height: 8),
              ApprovedItemCommunicationActions(itemId: item.id!),
            ],

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  // REUSABLE DETAIL ROW

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.findItSurfaceSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: context.findItAccent,
              size: 21,
            ),
          ),

          const SizedBox(width: 13),

          Text(
            '$title: ',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w800,
              color: context.findItText,
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: GoogleFonts.nunito(
                color: context.findItTextSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
