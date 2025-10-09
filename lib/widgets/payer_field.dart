import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/app_state.dart';

class PayerField extends StatelessWidget {
  const PayerField({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kto platil?',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => _showPayerModal(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF929292)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      appState.payer,
                      style: const TextStyle(
                        color: Colors.white,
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
          ],
        );
      },
    );
  }
  
  void _showPayerModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Consumer<AppState>(
        builder: (context, appState, child) {
          return Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Kto platil?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                ...appState.participants.map((participant) {
                  final isSelected = participant.name == appState.payer;
                  
                  return GestureDetector(
                    onTap: () async {
                      appState.setPayer(participant.name);
                      Navigator.pop(context);
                      final currentName = appState.currentUserName ?? 'Ty';
                      if (participant.name == currentName) {
                        // ak sa stal platcom aktuálny user, pýtaj si údaje
                        await _askForPayeeDetails(context, appState);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? const Color(0xFF5E18EA).withOpacity(0.2)
                            : const Color(0xFF2A2A2A),
                        border: Border.all(
                          color: isSelected 
                              ? const Color(0xFF5E18EA)
                              : const Color(0xFFD9D9D9),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        participant.name,
                        style: TextStyle(
                          color: isSelected 
                              ? const Color(0xFF5E18EA)
                              : Colors.white,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }),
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
          );
        },
      ),
    );
  }

  Future<void> _askForPayeeDetails(BuildContext context, AppState appState) async {
    final nameController = TextEditingController(text: appState.payeeName.isNotEmpty ? appState.payeeName : (appState.currentUserName ?? ''));
    final ibanController = TextEditingController(text: appState.payeeIban.startsWith('SK') ? appState.payeeIban : '');
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Nastaviť platobné údaje', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Celé meno',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF929292))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF5E18EA))),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'IBAN (napr. SK... )',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF929292))),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF5E18EA))),
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Zrušiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
              TextButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  final iban = ibanController.text.replaceAll(' ', '').toUpperCase();
                  final ok = name.isNotEmpty && iban.startsWith('SK') && iban.length >= 24;
                  if (!ok) {
                    setState(() => error = 'Zadajte platný IBAN a meno');
                    return;
                  }
                  appState.setPayee(iban: iban, name: name);
                  Navigator.pop(context);
                },
                child: const Text('Uložiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
            ],
          ),
        );
      },
    );
  }
}
