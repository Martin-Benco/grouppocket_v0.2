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
              behavior: HitTestBehavior.opaque,
              onTap: () {
                print('DEBUG PayerField: GestureDetector tapped - opening modal');
                _showPayerModal(context);
              },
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
    print('DEBUG PayerField: _showPayerModal called');
    final appState = context.read<AppState>();
    print('DEBUG PayerField: Current payer: ${appState.payer}');
    print('DEBUG PayerField: Participants count: ${appState.participants.length}');
    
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
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      print('DEBUG PayerField: Participant tapped: ${participant.name}');
                      print('DEBUG PayerField: Before setPayer - payer: ${appState.payer}');
                      
                      // Jednoduchá zmena platiteľa - bez dialógov a obmedzení
                      appState.setPayer(participant.name, shouldPromptForVerification: false);
                      
                      print('DEBUG PayerField: After setPayer - payer: ${appState.payer}');
                      Navigator.pop(context);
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

}
