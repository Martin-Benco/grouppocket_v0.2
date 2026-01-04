import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/pocket_state.dart';
import '../models/pocket_data.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'create_pocket_screen.dart';
import 'join_pocket_screen.dart';
import 'pocket_detail_screen.dart';
import 'connect_school_screen.dart';

class PocketsHomeScreen extends StatefulWidget {
  const PocketsHomeScreen({super.key});

  @override
  State<PocketsHomeScreen> createState() => _PocketsHomeScreenState();
}

class _PocketsHomeScreenState extends State<PocketsHomeScreen> {
  @override
  void initState() {
    super.initState();
    // Load pockets when screen is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PocketState>().loadMyPockets();
        _checkSchoolConnection();
      }
    });
  }

  Future<void> _checkSchoolConnection() async {
    if (!mounted) return;
    
    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;
      if (userId == null) return;

      final firebaseService = context.read<FirebaseService>();
      final profile = await firebaseService.getUserProfileFromFirestore(userId);
      
      final schoolId = profile?['schoolId'] as String?;
      
      // Show soft gate if no school connected
      if (schoolId == null && mounted) {
        _showSchoolConnectionDialog();
      }
    } catch (e) {
      print('Error checking school connection: $e');
    }
  }

  void _showSchoolConnectionDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Pripoj sa ku škole',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Na používanie Pockets pre školy sa pripoj ku škole pomocou kódu, ktorý ti poskytol správca.',
          style: GoogleFonts.poppins(
            color: const Color(0xFF9CA3AF),
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Neskôr'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ConnectSchoolScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E18EA),
            ),
            child: const Text('Pripojiť školu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SafeArea(
        child: Consumer<PocketState>(
          builder: (context, pocketState, child) {
            if (pocketState.isLoadingPockets) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                ),
              );
            }

            if (pocketState.error != null) {
              return _buildErrorState(context, pocketState);
            }

            if (pocketState.myPockets.isEmpty) {
              return _buildEmptyState(context);
            }

            return _buildPocketsList(context, pocketState);
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            size: 80,
            color: Color(0xFF5E18EA),
          ),
          const SizedBox(height: 24),
          Text(
            'Moje Pockety',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Zatiaľ nemáš žiadne pockety.\nVytvor nový alebo sa pripoj cez pozvánkový kód.',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF9CA3AF),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreatePocketScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E18EA),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Vytvoriť Pocket',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const JoinPocketScreen()),
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF5E18EA)),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Pripojiť sa cez kód',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF5E18EA),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPocketsList(BuildContext context, PocketState pocketState) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Moje Pockety',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const JoinPocketScreen()),
                      );
                    },
                    icon: const Icon(Icons.person_add, color: Colors.white),
                    tooltip: 'Pripojiť sa',
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreatePocketScreen()),
                      );
                    },
                    icon: const Icon(Icons.add, color: Color(0xFF5E18EA)),
                    tooltip: 'Vytvoriť pocket',
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: pocketState.myPockets.length,
            itemBuilder: (context, index) {
              final pocket = pocketState.myPockets[index];
              return _buildPocketCard(context, pocket);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPocketCard(BuildContext context, pocket) {
    final progress = pocket.targetAmount != null && pocket.targetAmount! > 0
        ? (pocket.targetAmount! > 0 ? 0.5 : 0.0) // Simplified - would need actual calculation
        : null;

    return Card(
      color: const Color(0xFF1A1A1A),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PocketDetailScreen(pocketId: pocket.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      pocket.title,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (pocket.status == PocketStatus.archived)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF374151),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Archivovaný',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                ],
              ),
              if (pocket.description != null && pocket.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  pocket.description!,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF9CA3AF),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (progress != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: const Color(0xFF374151),
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                          minHeight: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      pocket.targetAmount != null
                          ? '${pocket.targetAmount!.toStringAsFixed(0)} €'
                          : '',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 16,
                    color: const Color(0xFF9CA3AF),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Aktívny',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF9CA3AF),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: const Color(0xFF9CA3AF),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, PocketState pocketState) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(height: 24),
            Text(
              pocketState.error ?? 'Chyba',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            // Debug details (only in debug mode)
            if (pocketState.errorDetails != null) ...[
              const SizedBox(height: 16),
              ExpansionTile(
                title: Text(
                  'Detaily (debug)',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
                backgroundColor: const Color(0xFF1A1A1A),
                collapsedBackgroundColor: const Color(0xFF1A1A1A),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          pocketState.errorDetails!,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: const Color(0xFF9CA3AF),
                          ).copyWith(fontFamily: 'monospace'),
                        ),
                        // If error contains Firebase Console link, show clickable button
                        if (pocketState.errorDetails?.contains('https://console.firebase.google.com') == true) ...[
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              final linkMatch = RegExp(r'https://console\.firebase\.google\.com[^\s\n]+')
                                  .firstMatch(pocketState.errorDetails ?? '');
                              if (linkMatch != null) {
                                final url = linkMatch.group(0)!;
                                // For web, use window.open
                                // For mobile, would need url_launcher package
                                if (Uri.tryParse(url) != null) {
                                  // Show dialog with link and copy button
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      backgroundColor: const Color(0xFF1A1A1A),
                                      title: Text(
                                        'Vytvoriť index v Firebase',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '1. Skopírujte link nižšie',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: const Color(0xFF9CA3AF),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          SelectableText(
                                            url,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              color: const Color(0xFF5E18EA),
                                            ).copyWith(fontFamily: 'monospace'),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            '2. Otvorte link v prehliadači',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: const Color(0xFF9CA3AF),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '3. Kliknite "Create Index"',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: const Color(0xFF9CA3AF),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '4. Počkajte 2-5 minút',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: const Color(0xFF9CA3AF),
                                            ),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            // Copy to clipboard (web)
                                            // Note: For web, clipboard API is available
                                            Navigator.pop(context);
                                          },
                                          child: Text(
                                            'Zavrieť',
                                            style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.link, size: 16),
                            label: Text(
                              'Zobraziť link na vytvorenie indexu',
                              style: GoogleFonts.poppins(fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5E18EA),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                pocketState.clearError();
                pocketState.loadMyPockets();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              child: Text(
                'Skúsiť znova',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

