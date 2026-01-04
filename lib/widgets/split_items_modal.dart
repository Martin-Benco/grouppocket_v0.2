import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';

class SplitItemsModal extends StatefulWidget {
  const SplitItemsModal({super.key});

  @override
  State<SplitItemsModal> createState() => _SplitItemsModalState();
}

class _SplitItemsModalState extends State<SplitItemsModal> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          const Text(
            'Rozdeliť na položky',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          
          // Progress bar section - zobraz koľko z celkovej sumy je rozdelené
          Consumer<AppState>(
            builder: (context, appState, child) {
              final totalAmount = appState.amount; // Celková suma zadaná hore
              final splitAmount = appState.totalSplitItemsAmount; // Suma rozdelená do položiek
              final remaining = (totalAmount - splitAmount).clamp(0.0, totalAmount);
              final progress = totalAmount > 0 ? (splitAmount / totalAmount).clamp(0.0, 1.0) : 0.0;
              
              return Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  border: Border.all(color: const Color(0xFF5E18EA), width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Celková suma:',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${totalAmount.toStringAsFixed(2)} €',
                          style: const TextStyle(
                            color: Color(0xFF5E18EA),
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Progress bar
                    Stack(
                      children: [
                        Container(
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: progress,
                          child: Container(
                            height: 24,
                            decoration: BoxDecoration(
                              color: progress >= 1.0 
                                  ? const Color(0xFF10B981) 
                                  : const Color(0xFF5E18EA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Center(
                            child: Text(
                              '${splitAmount.toStringAsFixed(2)} / ${totalAmount.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          
          // Add item section
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Názov položky',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    filled: true,
                    fillColor: Color(0xFF2A2A2A),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    contentPadding: EdgeInsets.all(12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 100,
                child: TextField(
                  controller: _amountController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Suma',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    filled: true,
                    fillColor: Color(0xFF2A2A2A),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFD9D9D9)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    contentPadding: EdgeInsets.all(12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48, // Rovnaká výška ako TextField (48 je default výška)
                child: ElevatedButton(
                  onPressed: _addItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5E18EA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Pridať'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Items list with separation
          Consumer<AppState>(
            builder: (context, appState, child) {
              final assignedItems = <MapEntry<int, SplitItem>>[];
              final unassignedItems = <MapEntry<int, SplitItem>>[];
              
              appState.splitItems.asMap().entries.forEach((entry) {
                if (entry.value.isAssigned) {
                  assignedItems.add(entry);
                } else {
                  unassignedItems.add(entry);
                }
              });
              
              return Column(
                children: [
                  // Všetci položky (prvý)
                  if (unassignedItems.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.radio_button_unchecked,
                            color: Color(0xFFFFA500),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Všetci (${unassignedItems.length})',
                            style: const TextStyle(
                              color: Color(0xFFFFA500),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...unassignedItems.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    
                    // Nájdeme participant ak je priradený
                    final assignedParticipant = item.assignedParticipantName != null
                        ? appState.participants.firstWhere(
                            (p) => p.name == item.assignedParticipantName || p.nickname == item.assignedParticipantName,
                            orElse: () => appState.participants.first,
                          )
                        : null;
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A2A2A),
                        border: Border.all(
                          color: item.isAssigned ? const Color(0xFF5E18EA) : const Color(0xFFD9D9D9),
                          width: item.isAssigned ? 2 : 1,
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
                                if (item.isAssigned && assignedParticipant != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '→ ${assignedParticipant.nickname.isNotEmpty && assignedParticipant.nickname != assignedParticipant.name ? assignedParticipant.nickname : assignedParticipant.name}',
                                      style: const TextStyle(
                                        color: Color(0xFF5E18EA),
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
                          if (item.isAssigned)
                            GestureDetector(
                              onTap: () => appState.unassignItem(index),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF9CA3AF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.link_off,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => appState.removeSplitItem(index),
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
                          ),
                        ],
                      ),
                    );
                    }),
                    const SizedBox(height: 16),
                  ],
                  
                  // Priradené položky (druhé)
                  if (assignedItems.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Color(0xFF10B981),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Priradené (${assignedItems.length})',
                            style: const TextStyle(
                              color: Color(0xFF10B981),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...assignedItems.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      
                      // Nájdeme participant ak je priradený
                      final assignedParticipant = item.assignedParticipantName != null
                          ? appState.participants.firstWhere(
                              (p) => p.name == item.assignedParticipantName || p.nickname == item.assignedParticipantName,
                              orElse: () => appState.participants.first,
                            )
                          : null;
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          border: Border.all(
                            color: item.isAssigned ? const Color(0xFF5E18EA) : const Color(0xFFD9D9D9),
                            width: item.isAssigned ? 2 : 1,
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
                                  if (item.isAssigned && assignedParticipant != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '→ ${assignedParticipant.nickname.isNotEmpty && assignedParticipant.nickname != assignedParticipant.name ? assignedParticipant.nickname : assignedParticipant.name}',
                                        style: const TextStyle(
                                          color: Color(0xFF5E18EA),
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
                            if (item.isAssigned)
                              GestureDetector(
                                onTap: () => appState.unassignItem(index),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF9CA3AF),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.link_off,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () => appState.removeSplitItem(index),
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
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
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
  
  void _addItem() {
    final name = _nameController.text.trim();
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    
    if (name.isNotEmpty && amount > 0) {
      context.read<AppState>().addSplitItem(name, amount);
      _nameController.clear();
      _amountController.clear();
    }
  }
}
