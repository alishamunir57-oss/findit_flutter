import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/claim_contact_model.dart';
import '../screens/claim_chat_screen.dart';
import '../services/communication_service.dart';

class ClaimCommunicationActions extends StatelessWidget {
  final String claimId;

  const ClaimCommunicationActions({super.key, required this.claimId});

  Future<void> _openContactOptions(BuildContext context) async {
    try {
      final contact = await CommunicationService.getOtherParticipantContact(
        claimId,
      );
      if (!context.mounted) return;

      await showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => _ContactOptions(contact: contact),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load contact details: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ClaimChatScreen(claimId: claimId),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Chat'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _openContactOptions(context),
            icon: const Icon(Icons.call_outlined),
            label: const Text('Direct Contact'),
          ),
        ),
      ],
    );
  }
}

class ApprovedItemCommunicationActions extends StatefulWidget {
  final String itemId;

  const ApprovedItemCommunicationActions({super.key, required this.itemId});

  @override
  State<ApprovedItemCommunicationActions> createState() =>
      _ApprovedItemCommunicationActionsState();
}

class _ApprovedItemCommunicationActionsState
    extends State<ApprovedItemCommunicationActions> {
  late Future<String?> _approvedClaim;

  @override
  void initState() {
    super.initState();
    _loadApprovedClaim();
  }

  @override
  void didUpdateWidget(covariant ApprovedItemCommunicationActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemId != widget.itemId) {
      _loadApprovedClaim();
    }
  }

  void _loadApprovedClaim() {
    _approvedClaim = CommunicationService.getApprovedClaimForItem(
      widget.itemId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _approvedClaim,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Could not check approved claim: ${snapshot.error}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
        }

        final claimId = snapshot.data;
        if (claimId == null || claimId.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ClaimCommunicationActions(claimId: claimId),
        );
      },
    );
  }
}

class _ContactOptions extends StatelessWidget {
  final ClaimContactModel contact;

  const _ContactOptions({required this.contact});

  Future<void> _launchContact(BuildContext context, Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No compatible app was found.')),
        );
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open contact app: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = contact.phone.trim();
    final whatsappPhone = phone.replaceAll(RegExp(r'\D'), '');

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          runSpacing: 8,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(contact.fullName),
              subtitle: Text(
                phone.isEmpty
                    ? 'No phone number is registered.'
                    : 'Choose how to contact this user.',
              ),
            ),
            if (phone.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Call'),
                onTap: () =>
                    _launchContact(context, Uri(scheme: 'tel', path: phone)),
              ),
            if (whatsappPhone.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: const Text('WhatsApp'),
                onTap: () => _launchContact(
                  context,
                  Uri.https('wa.me', '/$whatsappPhone'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
