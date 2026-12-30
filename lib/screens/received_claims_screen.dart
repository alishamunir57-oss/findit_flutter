import 'package:flutter/material.dart';

import '../models/claim_model.dart';
import '../services/claim_service.dart';
import '../theme/app_theme.dart';
import '../widgets/claim_communication_actions.dart';

class ReceivedClaimsScreen extends StatefulWidget {
  const ReceivedClaimsScreen({super.key});

  @override
  State<ReceivedClaimsScreen> createState() => _ReceivedClaimsScreenState();
}

class _ReceivedClaimsScreenState extends State<ReceivedClaimsScreen> {
  late Future<List<Map<String, dynamic>>> _claimsFuture;
  final Set<String> _processingClaimIds = {};

  @override
  void initState() {
    super.initState();
    _loadClaims();
  }

  void _loadClaims() {
    _claimsFuture = ClaimService.getReceivedClaims();
  }

  Future<void> _refreshClaims() async {
    setState(_loadClaims);
    await _claimsFuture;
  }

  Future<void> _updateStatus(String claimId, String status) async {
    if (_processingClaimIds.contains(claimId)) return;
    setState(() => _processingClaimIds.add(claimId));

    try {
      await ClaimService.updateClaimStatus(
        claimId: claimId,
        newStatus: status,
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(status == 'approved'
              ? 'Claim approved. The claimant has been notified.'
              : 'Claim rejected. The claimant has been notified.'),
          backgroundColor: status == 'approved' ? Colors.green : Colors.red,
        ),
      );
      setState(_loadClaims);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
      setState(_loadClaims);
    } finally {
      if (mounted) setState(() => _processingClaimIds.remove(claimId));
    }
  }

  Future<void> _confirmDecision({
    required String claimId,
    required String status,
    required String itemTitle,
  }) async {
    final approve = status == 'approved';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Approve claim?' : 'Reject claim?'),
        content: Text(
          approve
              ? 'Approve the claim for "$itemTitle"? The item will be marked as claimed and the claimant will be notified.'
              : 'Reject the claim for "$itemTitle"? The claimant will be notified.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? context.findItAccent : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _updateStatus(claimId, status);
    }
  }

  Widget _buildClaimCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final ClaimModel claim = data['claim'];
    final String itemTitle = data['item_title'] ?? 'Unknown item';
    final String status = claim.status;
    final String claimId = claim.id?.toString() ?? '';
    final bool processing = _processingClaimIds.contains(claimId);

    final Color statusColor = status == 'approved'
        ? Colors.green
        : status == 'rejected'
            ? Colors.red
            : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.findItSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                color: context.findItAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  itemTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Claimant verification details',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: context.findItText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            claim.verificationDetails,
            style: TextStyle(color: context.findItText, height: 1.5),
          ),
          const SizedBox(height: 12),
          Text(
            'Claimant ID: ${claim.claimantId}',
            style: TextStyle(
              color: context.findItTextSoft,
              fontSize: 11,
            ),
          ),
          if (claim.createdAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Submitted: ${claim.createdAt!.toLocal().toString().split('.').first}',
              style: TextStyle(
                color: context.findItTextSoft,
                fontSize: 12,
              ),
            ),
          ],
          if (status == 'approved' && claimId.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClaimCommunicationActions(claimId: claimId),
          ],
          if (status == 'pending') ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: processing || claimId.isEmpty
                        ? null
                        : () => _confirmDecision(
                              claimId: claimId,
                              status: 'rejected',
                              itemTitle: itemTitle,
                            ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: processing || claimId.isEmpty
                        ? null
                        : () => _confirmDecision(
                              claimId: claimId,
                              status: 'approved',
                              itemTitle: itemTitle,
                            ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.findItAccent,
                      foregroundColor: Colors.white,
                    ),
                    child: processing
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Approve'),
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
      backgroundColor: context.findItBackground,
      appBar: AppBar(
        title: const Text('Received Claims'),
        backgroundColor: context.findItSurface,
        foregroundColor: context.findItText,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh claims',
            onPressed: _refreshClaims,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _claimsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Could not load claims:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => setState(_loadClaims),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final claims = snapshot.data ?? [];
          if (claims.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshClaims,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 180),
                  Icon(
                    Icons.inbox_outlined,
                    size: 65,
                    color: context.findItTextSoft,
                  ),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'No claims received yet.',
                      style: TextStyle(
                        color: context.findItTextSoft,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshClaims,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: claims.length,
              itemBuilder: (context, index) =>
                  _buildClaimCard(context, claims[index]),
            ),
          );
        },
      ),
    );
  }
}
