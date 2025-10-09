import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:html' as html; // web-only open
import 'dart:async';
import 'package:qr_flutter/qr_flutter.dart';
import '../providers/app_state.dart';
import '../widgets/animated_amount_input.dart';
import '../widgets/participants_card.dart';
import '../widgets/payer_field.dart';
import '../widgets/split_items_field.dart';
import '../widgets/action_buttons.dart';

class QuickSplitScreen extends StatefulWidget {
  const QuickSplitScreen({super.key});

  @override
  State<QuickSplitScreen> createState() => _QuickSplitScreenState();
}

class _QuickSplitScreenState extends State<QuickSplitScreen> {
  bool _payPressed = false;
  bool _askedPayeeOnce = false;
  String? _lastPayerPrompted;
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final double horizontalPadding = width <= 420 ? 20 : (width <= 768 ? 32 : 40);
    final double maxContentWidth = width <= 480 ? 420 : (width <= 1024 ? 560 : 720);
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 30),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _maybeAskPayee(context),
            const SizedBox(height: 24), // väčšia medzera pred prvým nadpisom
            // Page title
            Text(
              'Pridať platbu',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12), // menšia medzera po nadpise
            
            // Amount input section - veľký šedý text
            _buildAmountSection(),
            const SizedBox(height: 12), // jednotná menšia medzera medzi položkami
            
            // Split items field
            const SplitItemsField(),
            const SizedBox(height: 12),
            
            // Receipt scanner button
            _buildReceiptScannerButton(context),
            const SizedBox(height: 32), // väčšia medzera pred ďalším nadpisom
            
            // Split between section
            _buildSplitBetweenSection(),
            const SizedBox(height: 32), // väčšia medzera pred ďalším nadpisom
            
            // Who paid section
            const PayerField(),
            const SizedBox(height: 32), // väčšia medzera nad tlačidlom
            
            // Action buttons - len Zaplatiť tlačidlo
            _buildPayButton(),
          ],
        ),
          ),
        ),
      ),
    );
  }
  
  Widget _maybeAskPayee(BuildContext context) {
    final appState = context.watch<AppState>();
    final currentName = appState.currentUserName ?? 'Ty';
    final isCurrentPayer = appState.payer == currentName;
    // Automatické pýtanie platobných údajov je vypnuté.
    // Údaje sa vyžadujú len pri kliknutí na "Zaplatiť" alebo pri pripojení cez link
    // ak používateľ odpovie "Áno" na otázku "Zaplatil si niečo za skupinu?"
    return const SizedBox.shrink();
  }

  Future<void> _askForPayeeDetails(AppState appState) async {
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
                  // premenuj aktuálneho používateľa z "Ty" na celé meno a nastav payee
                  appState.renameCurrentUser(name);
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
  
  Widget _buildAmountSection() {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        return GestureDetector(
          onTap: () => _showAmountEditDialog(context, appState),
          child: Container(
            height: 80,
            child: Text(
              '${appState.amount.toStringAsFixed(2)}€',
              style: GoogleFonts.poppins(
                fontSize: 64,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF929292),
              ),
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildReceiptScannerButton(BuildContext context) {
    return OutlinedButton(
      onPressed: () => _handleReceiptScan(context),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF5E18EA),
        side: const BorderSide(
          color: Color(0xFF5E18EA),
          width: 2,
          style: BorderStyle.solid,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '📷',
            style: TextStyle(fontSize: 20),
          ),
          SizedBox(width: 8),
          Text(
            'Naskenuj bloček',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
  
  void _handleReceiptScan(BuildContext context) {
    // Pre mobilnú verziu: zatiaľ len placeholder
    // V budúcnosti tu môžeme implementovať kameru + OCR
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '📱',
              style: TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 16),
            const Text(
              'Funkcia bude čoskoro dostupná',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Skenovanie bločku s automatickým rozpoznaním položiek príde v nasledujúcej verzii.',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showAmountEditDialog(BuildContext context, AppState appState) {
    final controller = TextEditingController(text: appState.amount.toStringAsFixed(2));
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          'Zadať sumu',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*([.,]\d{0,2})?$')),
          ],
          decoration: const InputDecoration(
            hintText: 'Suma v €',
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
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Zrušiť',
              style: TextStyle(color: Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () {
              final normalized = controller.text.replaceAll(',', '.');
              final amount = double.tryParse(normalized) ?? 0.0;
              appState.setAmount(amount);
              Navigator.pop(context);
            },
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSplitBetweenSection() {
    return Consumer<AppState>(
      builder: (context, appState, child) {
            return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rozdeliť medzi',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                // Plus vpravo
                IconButton(
                  onPressed: () async {
                    final id = await appState.ensureQuickSplitCreated();
                    if (id == null) return;
                    final origin = Uri.base.origin; // http://localhost:8080
                    final shareUrl = '$origin/?qs=$id';
                    _showShareDialog(context, shareUrl);
                  },
                  icon: const Icon(Icons.add, color: Color(0xFF5E18EA)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12), // menšia medzera po nadpise
            const ParticipantsCard(),
          ],
        );
      },
    );
  }
  
  Widget _buildPayButton() {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        final currentName = appState.currentUserName ?? 'Ty';
        final isPayerMe = appState.payer == currentName;
        final me = appState.participants.firstWhere(
          (p) => p.name == currentName,
          orElse: () => appState.participants.first,
        );
        final hasConfigured = appState.payeeIban.isNotEmpty && appState.payeeName.isNotEmpty && appState.payeeIban.toUpperCase().startsWith('SK');
        final canPay = hasConfigured && !isPayerMe && (me.selected && me.amount > 0) && !me.isPaid;
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              if (!hasConfigured && isPayerMe) {
                _askForPayeeDetails(appState);
                return;
              }
              if (!canPay) return;
              setState(() {
                _payPressed = true;
              });
              _handlePayMeForYou();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: (!hasConfigured)
                  ? (isPayerMe ? const Color(0xFF5E18EA) : const Color(0xFF6B7280))
                  : (!canPay ? const Color(0xFF6B7280) : (_payPressed ? const Color(0xFFEF4444) : const Color(0xFF5E18EA))),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size.fromHeight(58),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(225),
              ),
            ),
            child: Text(
              !hasConfigured
                  ? (isPayerMe ? 'Doplniť platobné údaje' : 'Doplň príjemcu')
                  : (!canPay ? 'Nemáš čo platiť' : 'Zaplatiť'),
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ).animate().fadeIn(delay: 800.ms, duration: 600.ms).slideY(begin: 0.2, end: 0);
      },
    );
  }
  
  void _handlePayMeForYou() {
    final appState = context.read<AppState>();
    if (appState.amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zadajte sumu väčšiu ako 0'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    final currentName = appState.currentUserName ?? 'Ty';
    final me = appState.participants.firstWhere((p) => p.name == currentName, orElse: () => appState.participants.first);
    final amount = me.selected ? me.amount : 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Žiadna suma na platenie pre „Ty“'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    final iban = appState.payeeIban;
    final cc = appState.currency;
    final msg = 'Platba za QuickSplit';
    final cn = appState.payeeName;

    final uri = Uri(
      scheme: 'https',
      host: 'payme.sk',
      path: '/',
      queryParameters: {
        'V': '1', // verzia štandardu
        'IBAN': iban,
        'AM': amount.toStringAsFixed(2),
        'CC': cc,
        'MSG': msg,
        'CN': cn,
      },
    );
    _openExternal(uri);
    _showPaymentPendingDialog(currentName, amount, iban, cn, cc, msg);
  }

  void _showPaymentPendingDialog(
    String currentName,
    double amount,
    String iban,
    String cn,
    String cc,
    String msg,
  ) {
    double progress = 0.0;
    const totalMs = 60000;
    const tickMs = 100;
    int elapsed = 0;
    Timer? timer;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        timer ??= Timer.periodic(const Duration(milliseconds: tickMs), (t) {
          elapsed += tickMs;
          progress = (elapsed / totalMs).clamp(0.0, 1.0);
          if (elapsed >= totalMs) {
            t.cancel();
            // auto-confirm po minúte
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
            context.read<AppState>().markParticipantPaid(currentName);
          } else {
            // vyžiadaj rebuild dialogu
            (context as Element).markNeedsBuild();
          }
        });

        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Potvrdzujeme platbu', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Po návrate z banky potvrď platbu, alebo počkaj na automatické potvrdenie.', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF2A2A2A),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF5E18EA)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _showPaymentDetails(amount, iban, cn, cc, msg);
              },
              child: const Text('Chcem platobné údaje', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5E18EA), foregroundColor: Colors.white),
              onPressed: () {
                timer?.cancel();
                context.read<AppState>().markParticipantPaid(currentName);
                Navigator.of(context).pop();
              },
              child: const Text('Podarilo sa mi zaplatiť'),
            ),
          ],
        );
      },
    ).then((_) {
      timer?.cancel();
    });
  }

  void _showPaymentDetails(double amount, String iban, String cn, String cc, String msg) {
    final formatted = amount.toStringAsFixed(2);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Platobné údaje', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('IBAN', iban),
            const SizedBox(height: 8),
            _kv('Príjemca', cn),
            const SizedBox(height: 8),
            _kv('Suma', '$formatted $cc'),
            const SizedBox(height: 8),
            _kv('Správa', msg),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Zavrieť', style: TextStyle(color: Color(0xFF5E18EA))),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(k, style: const TextStyle(color: Colors.white70)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SelectableText(v, style: const TextStyle(color: Colors.white)),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: v));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Skopírované do schránky')),
            );
          },
          icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          tooltip: 'Kopírovať',
        ),
      ],
    );
  }

  void _showShareDialog(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Zdieľať QuickSplit', style: TextStyle(color: Colors.white)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Odkaz skopíruj a otvor v druhom okne:', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              SelectableText(url, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: () {
                    html.window.open(url, '_blank');
                  },
                  child: SizedBox(
                    width: 204,
                    height: 204,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: QrImageView(
                        data: url,
                        version: QrVersions.auto,
                        size: 180,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link skopírovaný')));
              },
              child: const Text('Kopírovať', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
            TextButton(
              onPressed: () {
                html.window.open(url, '_blank');
                Navigator.pop(context);
              },
              child: const Text('Otvoriť', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
          ],
        );
      },
    );
  }

  void _openExternal(Uri url) {
    // Flutter web: otvor do novej karty
    html.window.open(url.toString(), '_blank');
  }
}
