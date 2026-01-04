import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';

class AddPocketScreen extends StatefulWidget {
  const AddPocketScreen({super.key});

  @override
  State<AddPocketScreen> createState() => _AddPocketScreenState();
}

class _AddPocketScreenState extends State<AddPocketScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  
  // Invite people
  final TextEditingController _inviteController = TextEditingController();
  final List<String> _invited = [];
  
  // Items
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _itemAmountController = TextEditingController();
  final List<_PocketItem> _items = [];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _inviteController.dispose();
    _itemNameController.dispose();
    _itemAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141414),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Nový Pocket', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            // 1) Názov
            _sectionTitle('Názov'),
            const SizedBox(height: 8),
            _field(
              controller: _titleController,
              hint: 'Napr. Dovolenka v Chorvátsku',
            ),
            const SizedBox(height: 20),
            // 1b) Cieľová suma
            _sectionTitle('Cieľová suma'),
            const SizedBox(height: 8),
            _field(
              controller: _amountController,
              hint: 'Suma v €',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*([.,]\d{0,2})?$')),
              ],
            ),
            const SizedBox(height: 20),
            // 2) Pozvi ľudí (emailové adresy)
            _sectionTitle('Pozvi ľudí (e‑mail)'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _field(
                    controller: _inviteController,
                    hint: 'napr. jana@example.com',
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _addInvite,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5E18EA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Pridať', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _invited.map((name) => _chip(name)).toList(),
            ),
            const SizedBox(height: 20),
            // 3) Položky
            _sectionTitle('Položky'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _field(
                    controller: _itemNameController,
                    hint: 'Názov položky',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                    controller: _itemAmountController,
                    hint: 'Suma',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*([.,]\d{0,2})?$')),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _addItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5E18EA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Pridať', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._items.asMap().entries.map((e) => _itemTile(e.key, e.value)),
            const SizedBox(height: 24),
            // Cieľ vs. položky sumár
            _summaryCard(),
            const SizedBox(height: 24),
            // (opakované pockety odstránené)
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5E18EA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  minimumSize: const Size.fromHeight(58),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(225),
                  ),
                ),
                onPressed: _save,
                child: Text(
                  'Vytvoriť',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(text, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16));

  Widget _field({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
        filled: true,
        fillColor: const Color(0xFF2A2A2A),
        border: const OutlineInputBorder(
          borderSide: BorderSide(color: Color(0xFFD9D9D9)),
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Color(0xFFD9D9D9)),
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF5E18EA)),
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
    );
  }

  Widget _chip(String name) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD9D9D9)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name, style: const TextStyle(color: Colors.white)),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() => _invited.remove(name)),
            child: const Icon(Icons.close, size: 14, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _itemTile(int index, _PocketItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD9D9D9)),
      ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(item.name, style: const TextStyle(color: Colors.white, fontSize: 14)),
        ),
        Text('${item.amount.toStringAsFixed(2)} €', style: const TextStyle(color: Color(0xFF5E18EA), fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () => setState(() => _items.removeAt(index)),
          icon: const Icon(Icons.delete_outline, color: Colors.white70),
        ),
      ],
    ),
    );
  }

  Widget _summaryCard() {
    final target = double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0.0;
    final itemsTotal = _items.fold<double>(0.0, (sum, it) => sum + it.amount);
    final progress = target > 0 ? (itemsTotal / target).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFD9D9D9)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Zhrnutie', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              Text('${itemsTotal.toStringAsFixed(2)} / ${target.toStringAsFixed(2)} €', style: const TextStyle(color: Colors.white)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFF2A2A2A),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }

  void _addInvite() {
    final email = _inviteController.text.trim().toLowerCase();
    final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (email.isEmpty || !emailRe.hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Zadaj platný e‑mail')));
      return;
    }
    if (_invited.contains(email)) {
      _inviteController.clear();
      return;
    }
    setState(() {
      _invited.add(email);
      _inviteController.clear();
    });
  }

  void _addItem() {
    final name = _itemNameController.text.trim();
    final amount = double.tryParse(_itemAmountController.text.replaceAll(',', '.')) ?? 0.0;
    if (name.isEmpty || amount <= 0) return;
    setState(() {
      _items.add(_PocketItem(name: name, amount: amount));
      _itemNameController.clear();
      _itemAmountController.clear();
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Zadaj názov pocketu')));
      return;
    }
    Navigator.pop(context);
  }
}

class _PocketItem {
  final String name;
  final double amount;
  _PocketItem({required this.name, required this.amount});
}


