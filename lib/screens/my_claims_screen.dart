
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim_model.dart';
import '../services/claim_service.dart';
import '../theme/app_theme.dart';
import '../widgets/claim_communication_actions.dart';

class MyClaimsScreen extends StatefulWidget {
  const MyClaimsScreen({super.key});

  @override
  State<MyClaimsScreen> createState() => _MyClaimsScreenState();
}

class _MyClaimsScreenState extends State<MyClaimsScreen> {
  late Future<List<Map<String, dynamic>>> _claimsFuture;

  String selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadClaims();
  }

  void _loadClaims() {
    _claimsFuture = _fetchClaims();
  }

  Future<List<Map<String, dynamic>>> _fetchClaims() async {
    final claims = await ClaimService.getMyClaims();

    if (claims.isEmpty) return [];

    final itemIds = claims.map((c) => c.itemId).toSet().toList();

    final response = await Supabase.instance.client
        .from('items')
        .select('id, title, category, location, type, image_url')
        .inFilter('id', itemIds);

    final items = response as List;

    return claims.map((claim) {
      final matchingItems = items.where(
        (item) => item['id'].toString() == claim.itemId,
      );

      return {
        'claim': claim,
        'item': matchingItems.isEmpty ? null : matchingItems.first,
      };
    }).toList();
  }

  Future<void> _refresh() async {
    setState(_loadClaims);
    await _claimsFuture;
  }

  List<Map<String, dynamic>> _filterClaims(
    List<Map<String, dynamic>> claims,
  ) {
    if (selectedFilter == 'all') return claims;

    return claims.where((data) {
      final ClaimModel claim = data['claim'];
      return claim.status.toLowerCase() == selectedFilter;
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget _filterButton(BuildContext context, String value, String label) {
    final selected = selectedFilter == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => selectedFilter = value);
      },
      selectedColor: context.findItAccent.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        color: selected
            ? context.findItAccent
            : context.findItTextSoft,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected
            ? context.findItAccent
            : context.findItBorder,
      ),
    );
  }

  Widget _buildClaimCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final ClaimModel claim = data['claim'];
    final item = data['item'];

    final String title =
        item?['title']?.toString() ?? 'Item no longer available';

    final String location =
        item?['location']?.toString() ?? 'Location unavailable';

    final statusColor = _statusColor(claim.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: context.findItSurface,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: context.findItAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: context.findItAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.findItText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      location,
                      style: TextStyle(
                        color: context.findItTextSoft,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  claim.status == 'approved'
                      ? Icons.check_circle_outline
                      : claim.status == 'rejected'
                          ? Icons.cancel_outlined
                          : Icons.access_time,
                  size: 15,
                  color: statusColor,
                ),
                const SizedBox(width: 6),
                Text(
                  claim.status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Text(
            'Your verification details',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: context.findItText,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            claim.verificationDetails,
            style: TextStyle(
              color: context.findItText,
              height: 1.5,
              fontSize: 13,
            ),
          ),

          if (claim.createdAt != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: Colors.grey,
                ),
                const SizedBox(width: 7),
                Text(
                  'Submitted: ${claim.createdAt!.toLocal().toString().split('.').first}',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.findItTextSoft,
                  ),
                ),
              ],
            ),
          ],

          if (claim.status.toLowerCase() == 'approved' &&
              claim.id != null &&
              claim.id!.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClaimCommunicationActions(claimId: claim.id!),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.findItBackground,
      appBar: AppBar(
        title: Text(
          'My Claims',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: context.findItText,
          ),
        ),
        backgroundColor: context.findItSurface,
        foregroundColor: context.findItText,
        elevation: 0,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _claimsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 45,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Could not load your claims:\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(_loadClaims),
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          final allClaims = snapshot.data ?? [];
          final claims = _filterClaims(allClaims);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  'Track Your Claims',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: context.findItText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Keep track of the items you have claimed.',
                  style: TextStyle(color: context.findItTextSoft),
                ),
                const SizedBox(height: 20),

                Wrap(
                  spacing: 8,
                  children: [
                    _filterButton(context, 'all', 'All'),
                    _filterButton(context, 'pending', 'Pending'),
                    _filterButton(context, 'approved', 'Approved'),
                    _filterButton(context, 'rejected', 'Rejected'),
                  ],
                ),

                const SizedBox(height: 20),

                if (allClaims.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 90),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 65,
                          color: context.findItTextSoft,
                        ),
                        SizedBox(height: 15),
                        Text(
                          'You have not submitted any claims yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.findItTextSoft,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (claims.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 70),
                    child: Center(
                      child: Text(
                        'No claims found for this filter.',
                        style: TextStyle(color: context.findItTextSoft),
                      ),
                    ),
                  )
                else ...[
                  Text(
                    '${claims.length} claim(s) found',
                    style: TextStyle(
                      color: context.findItTextSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...claims.map((claim) => _buildClaimCard(context, claim)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
