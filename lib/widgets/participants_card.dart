import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../providers/app_state.dart';
import 'participants_modal.dart';

class ParticipantsCard extends StatelessWidget {
  const ParticipantsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF929292)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              ...appState.participants.asMap().entries.map((entry) {
                final index = entry.key;
                final participant = entry.value;
                
                return _buildParticipantItem(
                  context,
                  participant,
                  index,
                  appState.participants.length - 1 == index,
                );
              }),
              // Odstránené tlačidlo "Upraviť"
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildParticipantItem(
    BuildContext context,
    Participant participant,
    int index,
    bool isLast,
  ) {
    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Consumer<AppState>(
                builder: (context, appState, _) {
                  final isMe = (appState.currentUserName ?? 'Ty') == participant.name;
                  final displayName = isMe ? '${participant.name} (ty)' : participant.name;
                  return Text(
                    displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  );
                },
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _resolveBadgeColor(context, participant),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${participant.amount.toStringAsFixed(2)} €',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Positioned(
            left: 12,
            right: 12,
            bottom: 0,
            child: Container(
              height: 1,
              color: const Color(0xFF929292),
            ),
          ),
      ],
    );
  }
  
  Color _resolveBadgeColor(BuildContext context, Participant participant) {
    final appState = context.read<AppState>();
    // Permanentné zaplatené má prioritu
    if (participant.isPaid) {
      return const Color(0xFF10B981); // emerald-500
    }
    // Dočasná zelená pre aktuálneho platcu (vizuálne), bez zmeny isPaid
    if (participant.name == appState.payer) {
      return const Color(0xFF10B981);
    }
    // Záporné dlžoby červené
    if (participant.amount < 0) {
      return const Color(0xFFB91C1C); // red-700
    }
    // Inak neutrálne
    return const Color(0xFF374151);
  }
  
  // Zrušené modálne okno na úpravu účastníkov podľa požiadavky
}
