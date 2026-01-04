import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../providers/app_state.dart';

class ParticipantsCard extends StatelessWidget {
  final VoidCallback? onAddTap;
  
  const ParticipantsCard({super.key, this.onAddTap});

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
                  false, // Vždy zobraz separator, lebo na konci je "Pridať"
                );
              }),
              // Riadok "Pridať" s šípkou
              _buildAddParticipantRow(context, onAddTap),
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
        Consumer<AppState>(
          builder: (context, appState, _) {
            final hasSplitItems = appState.splitItems.isNotEmpty;
            final isMe = (appState.currentUserName ?? 'Tvorca Quicksplitu') == participant.name || 
                         (appState.currentUserName ?? 'Tvorca Quicksplitu') == participant.nickname;
            
            // Zobraz prezývku ak existuje, inak full name
            final displayName = participant.nickname.isNotEmpty && participant.nickname != participant.name 
                ? participant.nickname 
                : participant.name;
            
            final finalName = isMe ? '$displayName (ty)' : displayName;
            
            final assignedItems = appState.splitItems.where((item) => 
              item.assignedParticipantName == participant.name || 
              item.assignedParticipantName == participant.nickname
            ).toList();
            
            return GestureDetector(
              onTap: hasSplitItems ? () => _showAssignItemDialog(context, participant) : null,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            finalName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                          // Zobraz priradené položky
                          if (assignedItems.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: 4,
                                children: assignedItems.map((item) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF5E18EA).withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: const Color(0xFF5E18EA), width: 1),
                                    ),
                                    child: Text(
                                      item.name,
                                      style: const TextStyle(
                                        color: Color(0xFF5E18EA),
                                        fontSize: 11,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _resolveBadgeColor(context, appState, participant),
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
            );
          },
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
  
  Widget _buildAddParticipantRow(BuildContext context, VoidCallback? onAddTap) {
    return Stack(
      children: [
        GestureDetector(
          onTap: onAddTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pridať',
                  style: TextStyle(
                    color: Color(0xFF5E18EA),
                    fontSize: 16,
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Color(0xFF5E18EA),
                  size: 16,
                ),
              ],
            ),
          ),
        ),
        // Separator nad "Pridať"
        Positioned(
          left: 12,
          right: 12,
          top: 0,
          child: Container(
            height: 1,
            color: const Color(0xFF929292),
          ),
        ),
      ],
    );
  }
  
  Color _resolveBadgeColor(BuildContext context, AppState appState, Participant participant) {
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
  
  void _showAssignItemDialog(BuildContext context, Participant participant) {
    final appState = context.read<AppState>();
    final participantDisplayName = participant.nickname.isNotEmpty && participant.nickname != participant.name 
        ? participant.nickname 
        : participant.name;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (context) => _ParticipantItemsModal(
        participant: participant,
        participantDisplayName: participantDisplayName,
      ),
    );
  }
}

class _ParticipantItemsModal extends StatefulWidget {
  final Participant participant;
  final String participantDisplayName;
  
  const _ParticipantItemsModal({
    required this.participant,
    required this.participantDisplayName,
  });
  
  @override
  State<_ParticipantItemsModal> createState() => _ParticipantItemsModalState();
}

class _ParticipantItemsModalState extends State<_ParticipantItemsModal> {
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Položky pre ${widget.participantDisplayName}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            
            // Items list
            Consumer<AppState>(
              builder: (context, appState, child) {
                final allItems = appState.splitItems;
                
                if (allItems.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Žiadne položky',
                      style: TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 14,
                      ),
                    ),
                  );
                }
                
                return Column(
                  children: [
                    ...allItems.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      final isAssignedToThisParticipant = item.assignedParticipantName == widget.participant.name || 
                                                          item.assignedParticipantName == widget.participant.nickname;
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          border: Border.all(
                            color: isAssignedToThisParticipant 
                                ? const Color(0xFF5E18EA) 
                                : const Color(0xFFD9D9D9),
                            width: isAssignedToThisParticipant ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (isAssignedToThisParticipant)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text(
                                        '✓ Priradené',
                                        style: TextStyle(
                                          color: Color(0xFF10B981),
                                          fontSize: 12,
                                        ),
                                      ),
                                    )
                                  else if (item.isAssigned)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '→ ${item.assignedParticipantName}',
                                        style: const TextStyle(
                                          color: Color(0xFF9CA3AF),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${item.amount.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                color: Color(0xFF5E18EA),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isAssignedToThisParticipant)
                              GestureDetector(
                                onTap: () {
                                  appState.unassignItem(index);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Položka odobraná'),
                                      backgroundColor: Color(0xFF10B981),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              )
                            else if (!item.isAssigned)
                              GestureDetector(
                                onTap: () {
                                  appState.assignItemToParticipant(index, widget.participant.name);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Položka "${item.name}" priradená'),
                                      backgroundColor: const Color(0xFF10B981),
                                      duration: const Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF5E18EA),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFD9D9D9)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Zavrieť'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  
  // Zrušené modálne okno na úpravu účastníkov podľa požiadavky
}
