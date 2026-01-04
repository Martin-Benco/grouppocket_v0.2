import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import '../providers/pocket_state.dart';
import '../models/pocket_transaction.dart';
import '../models/pocket_member.dart';

class AddTransactionScreen extends StatefulWidget {
  final String pocketId;
  final String? initialMemberId;
  final TransactionType? initialType;

  const AddTransactionScreen({
    super.key,
    required this.pocketId,
    this.initialMemberId,
    this.initialType,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  TransactionType _selectedType = TransactionType.obligation;
  String? _selectedMemberId;

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
    if (widget.initialMemberId != null) {
      _selectedMemberId = widget.initialMemberId;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pocketState = context.read<PocketState>();
      pocketState.streamMembers(widget.pocketId);
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate() || !mounted) return;

    if (_selectedMemberId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vyberte člena'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
      return;
    }

    final pocketState = context.read<PocketState>();
    if (pocketState.isAddingTransaction) return;

    final amountText = _amountController.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Zadajte platnú sumu väčšiu ako 0'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
      return;
    }

    final success = await pocketState.addTransaction(
      pocketId: widget.pocketId,
      memberId: _selectedMemberId!,
      type: _selectedType,
      amount: amount,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transakcia pridaná'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pocketState.error ?? 'Chyba pri pridávaní transakcie'),
          backgroundColor: const Color(0xFFEF4444),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // Get member display name with fallback
  String _getMemberDisplayName(PocketMember member) {
    if (member.name.isNotEmpty && member.name != 'Používateľ' && member.name != 'Admin') {
      return member.name;
    }
    if (member.fullName != null && member.fullName!.isNotEmpty) {
      return member.fullName!;
    }
    if (member.email != null && member.email!.isNotEmpty) {
      return member.email!;
    }
    return 'Používateľ';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      appBar: AppBar(
        title: Text(
          'Pridať transakciu',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Type selection - Modern segmented control
                  Text(
                    'Typ transakcie',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF2A2A2A)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTypeChip(
                            'Záväzok',
                            'Niekto má doplatiť',
                            TransactionType.obligation,
                            Icons.remove_circle_outline,
                            const Color(0xFFEF4444),
                          ),
                        ),
                        Expanded(
                          child: _buildTypeChip(
                            'Príspevok',
                            'Niekto pridal peniaze',
                            TransactionType.contribution,
                            Icons.add_circle_outline,
                            const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Member selection
                  Text(
                    'Člen',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Consumer<PocketState>(
                    builder: (context, pocketState, child) {
                      if (pocketState.error != null && !pocketState.isLoadingMembers) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chyba: ${pocketState.error}',
                              style: const TextStyle(color: Color(0xFFEF4444)),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () {
                                pocketState.clearError();
                                pocketState.streamMembers(widget.pocketId);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5E18EA),
                              ),
                              child: const Text('Skúsiť znova'),
                            ),
                          ],
                        );
                      }
                      
                      if (pocketState.isLoadingMembers) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                            ),
                          ),
                        );
                      }

                      if (pocketState.currentMembers.isEmpty) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Žiadni členovia',
                              style: TextStyle(color: Color(0xFF9CA3AF)),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () {
                                pocketState.streamMembers(widget.pocketId);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5E18EA),
                              ),
                              child: const Text('Obnoviť'),
                            ),
                          ],
                        );
                      }

                      return DropdownButtonFormField<String>(
                        value: _selectedMemberId,
                        decoration: InputDecoration(
                          labelText: 'Vyberte člena *',
                          hintText: 'Vyberte člena',
                          labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                          hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                          enabledBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Color(0xFF929292)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Color(0xFF5E18EA)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          border: OutlineInputBorder(
                            borderSide: const BorderSide(color: Color(0xFF929292)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        dropdownColor: const Color(0xFF1A1A1A),
                        style: const TextStyle(color: Colors.white),
                        iconEnabledColor: Colors.white,
                        iconDisabledColor: const Color(0xFF9CA3AF),
                        items: pocketState.currentMembers.map((member) {
                          return DropdownMenuItem<String>(
                            value: member.id,
                            child: Text(
                              _getMemberDisplayName(member),
                              style: const TextStyle(color: Colors.white),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? value) {
                          setState(() {
                            _selectedMemberId = value;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Vyberte člena';
                          }
                          return null;
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  // Amount with preview
                  TextFormField(
                    controller: _amountController,
                    style: const TextStyle(color: Colors.white),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Suma *',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      suffixText: '€',
                      suffixStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF929292)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF5E18EA)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Zadajte sumu';
                      }
                      final amount = double.tryParse(value.trim().replaceAll(',', '.'));
                      if (amount == null || amount <= 0) {
                        return 'Zadajte platnú sumu väčšiu ako 0';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      setState(() {}); // Update preview
                    },
                  ),
                  // Preview line
                  if (_amountController.text.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final amountText = _amountController.text.trim().replaceAll(',', '.');
                        final amount = double.tryParse(amountText);
                        if (amount != null && amount > 0) {
                          final isObligation = _selectedType == TransactionType.obligation;
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF2A2A2A)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isObligation ? Icons.remove_circle : Icons.add_circle,
                                  color: isObligation ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Výsledok: ${isObligation ? '-' : '+'}${amount.toStringAsFixed(2)} €',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isObligation ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                  const SizedBox(height: 24),
                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    style: const TextStyle(color: Colors.white),
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Poznámka (voliteľné)',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF929292)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFF5E18EA)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Save button
                  Consumer<PocketState>(
                    builder: (context, pocketState, child) {
                      return ElevatedButton(
                        onPressed: pocketState.isAddingTransaction ? null : _saveTransaction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5E18EA),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: pocketState.isAddingTransaction
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(
                                'Pridať transakciu',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeChip(
    String label,
    String subtitle,
    TransactionType type,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : const Color(0xFF9CA3AF),
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: isSelected ? color.withOpacity(0.8) : const Color(0xFF6B7280),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
