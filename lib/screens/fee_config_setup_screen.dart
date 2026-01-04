import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/pocket_state.dart';
import '../models/fee_config.dart';

class FeeConfigSetupScreen extends StatefulWidget {
  final String pocketId;
  final FeeConfig? existingConfig;

  const FeeConfigSetupScreen({
    super.key,
    required this.pocketId,
    this.existingConfig,
  });

  @override
  State<FeeConfigSetupScreen> createState() => _FeeConfigSetupScreenState();
}

class _FeeConfigSetupScreenState extends State<FeeConfigSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _ibanController = TextEditingController();
  final _noteTemplateController = TextEditingController();

  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    if (widget.existingConfig != null) {
      final config = widget.existingConfig!;
      _enabled = config.enabled;
      _amountController.text = config.amountPerMember.toStringAsFixed(2);
      _ibanController.text = config.recipientIban;
      _noteTemplateController.text = config.paymentNoteTemplate;
    } else {
      _noteTemplateController.text = '{memberName}';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _ibanController.dispose();
    _noteTemplateController.dispose();
    super.dispose();
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate() || !mounted) return;

    final pocketState = context.read<PocketState>();
    final uid = pocketState.userId;
    if (uid == null) return;

    final amount = double.tryParse(_amountController.text.trim().replaceAll(',', '.'));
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

    final now = DateTime.now();
    final feeConfig = FeeConfig(
      enabled: _enabled,
      amountPerMember: amount,
      currency: 'EUR',
      recipientUserId: uid,
      recipientIban: _ibanController.text.trim().replaceAll(' ', '').toUpperCase(),
      paymentNoteTemplate: _noteTemplateController.text.trim(),
      createdAt: widget.existingConfig?.createdAt ?? now,
      updatedAt: now,
    );

    final success = await pocketState.updateFeeConfig(
      pocketId: widget.pocketId,
      feeConfig: feeConfig,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nastavenie platby uložené'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pocketState.error ?? 'Chyba pri ukladaní'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      appBar: AppBar(
        title: Text(
          widget.existingConfig != null ? 'Upraviť platbu' : 'Nastaviť platbu',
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
                  // Enable toggle
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Povoliť platbu',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Switch(
                        value: _enabled,
                        onChanged: (value) => setState(() => _enabled = value),
                        activeColor: const Color(0xFF5E18EA),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Amount per member
                  TextFormField(
                    controller: _amountController,
                    style: const TextStyle(color: Colors.white),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Suma na člena *',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      suffixText: 'EUR',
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
                  ),
                  const SizedBox(height: 24),
                  // Recipient IBAN
                  TextFormField(
                    controller: _ibanController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'IBAN príjemcu *',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      hintText: 'SK12 3456 7890 1234 5678 9012',
                      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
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
                        return 'Zadajte IBAN';
                      }
                      final iban = value.trim().replaceAll(' ', '').toUpperCase();
                      if (iban.length < 15 || iban.length > 34) {
                        return 'Neplatný IBAN';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  // Payment note template
                  TextFormField(
                    controller: _noteTemplateController,
                    style: const TextStyle(color: Colors.white),
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Šablóna poznámky *',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      hintText: 'Stužková 4.SC – {memberName}',
                      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                      helperText: 'Použite {memberName} pre meno člena',
                      helperStyle: const TextStyle(color: Color(0xFF6B7280)),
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
                        return 'Zadajte šablónu poznámky';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  // Save button
                  Consumer<PocketState>(
                    builder: (context, pocketState, child) {
                      return ElevatedButton(
                        onPressed: pocketState.isAddingTransaction ? null : _saveConfig,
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
                                'Uložiť',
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
}

