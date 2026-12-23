
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim_model.dart';
import '../services/claim_service.dart';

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

  Widget _filterButton(String value, String label) {
    final selected = selectedFilter == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => selectedFilter = value);
      },
      selectedColor: const Color(0xFF3157D5).withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: selected
            ? const Color(0xFF3157D5)
            : Colors.black54,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected
            ? const Color(0xFF3157D5)
            : Colors.grey.shade300,
      ),
    );
  }

  Widget _buildClaimCard(Map<String, dynamic> data) {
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
        color: Colors.white,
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
                  color: const Color(0xFF3157D5).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFF3157D5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF24345C),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      location,
                      style: const TextStyle(
                        color: Colors.grey,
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

          const Text(
            'Your verification details',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            claim.verificationDetails,
            style: const TextStyle(
              color: Colors.black87,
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
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        title: const Text(
          'My Claims',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF24345C),
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF24345C),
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
                const Text(
                  'Track Your Claims',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF24345C),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Keep track of the items you have claimed.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),

                Wrap(
                  spacing: 8,
                  children: [
                    _filterButton('all', 'All'),
                    _filterButton('pending', 'Pending'),
                    _filterButton('approved', 'Approved'),
                    _filterButton('rejected', 'Rejected'),
                  ],
                ),

                const SizedBox(height: 20),

                if (allClaims.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 90),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 65,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 15),
                        Text(
                          'You have not submitted any claims yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (claims.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 70),
                    child: Center(
                      child: Text(
                        'No claims found for this filter.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else ...[
                  Text(
                    '${claims.length} claim(s) found',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...claims.map(_buildClaimCard),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
