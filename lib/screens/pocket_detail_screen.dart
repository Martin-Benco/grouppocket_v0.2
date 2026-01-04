import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:html' as html;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../providers/pocket_state.dart';
import '../models/pocket_member.dart';
import '../models/pocket_transaction.dart';
import '../models/fee_config.dart';
import '../repositories/pocket_repository.dart';
import 'add_transaction_screen.dart';
import 'join_pocket_screen.dart';
import 'fee_config_setup_screen.dart';

class PocketDetailScreen extends StatefulWidget {
  final String pocketId;

  const PocketDetailScreen({super.key, required this.pocketId});

  @override
  State<PocketDetailScreen> createState() => _PocketDetailScreenState();
}

class _PocketDetailScreenState extends State<PocketDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    // Initialize with 2 tabs, will be updated if admin after members load
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final pocketState = context.read<PocketState>();
        pocketState.loadPocket(widget.pocketId);
        pocketState.streamMembers(widget.pocketId);
        pocketState.streamTransactions(widget.pocketId);
        
        // Wait a bit for members to load, then check admin status
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            final isAdmin = pocketState.isCurrentUserAdmin(widget.pocketId);
            if (isAdmin && _tabController.length != 3) {
              _tabController.dispose();
              _tabController = TabController(length: 3, vsync: this);
              setState(() => _isAdmin = isAdmin);
            } else if (!isAdmin && _tabController.length != 2) {
              _tabController.dispose();
              _tabController = TabController(length: 2, vsync: this);
              setState(() => _isAdmin = isAdmin);
            } else {
              setState(() => _isAdmin = isAdmin);
            }
          }
        });
      }
    });
  }

  void _updateTabControllerIfNeeded(PocketState pocketState) {
    final isAdmin = pocketState.isCurrentUserAdmin(widget.pocketId);
    if (isAdmin && _tabController.length != 3) {
      _tabController.dispose();
      _tabController = TabController(length: 3, vsync: this);
      if (mounted) setState(() => _isAdmin = isAdmin);
    } else if (!isAdmin && _tabController.length != 2) {
      _tabController.dispose();
      _tabController = TabController(length: 2, vsync: this);
      if (mounted) setState(() => _isAdmin = isAdmin);
    } else if (_isAdmin != isAdmin) {
      if (mounted) setState(() => _isAdmin = isAdmin);
    }
  }

  @override
  void dispose() {
    final pocketState = context.read<PocketState>();
    pocketState.clearCurrentPocket();
    _tabController.dispose();
    super.dispose();
  }

  // Calculate current balance from transactions
  double _calculateCurrentBalance(List<PocketTransaction> transactions) {
    double balance = 0.0;
    for (final tx in transactions) {
      if (tx.status == TransactionStatus.confirmed) {
        if (tx.type == TransactionType.contribution) {
          balance += tx.amount;
        } else if (tx.type == TransactionType.obligation) {
          balance -= tx.amount;
        }
      }
    }
    return balance;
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

  // Get member initials for avatar
  String _getMemberInitials(PocketMember member) {
    final name = _getMemberDisplayName(member);
    if (name.isEmpty || name == 'Používateľ') return '?';
    
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    if (name.length >= 2) {
      return name.substring(0, 2).toUpperCase();
    }
    return name[0].toUpperCase();
  }

  PreferredSizeWidget _buildAppBar(PocketState pocketState) {
    // Update TabController if needed (when members are loaded)
    _updateTabControllerIfNeeded(pocketState);
    
    final isAdmin = pocketState.isCurrentUserAdmin(widget.pocketId);
    
    return AppBar(
      title: Text(
        pocketState.currentPocket?.title ?? 'Pocket',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
      bottom: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFF5E18EA),
        unselectedLabelColor: const Color(0xFF9CA3AF),
        indicatorColor: const Color(0xFF5E18EA),
        tabs: isAdmin
            ? [
                const Tab(text: 'Členovia'),
                const Tab(text: 'História'),
                const Tab(text: 'Správa'),
              ]
            : [
                const Tab(text: 'Členovia'),
                const Tab(text: 'História'),
              ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PocketState>(
      builder: (context, pocketState, child) {
        return Scaffold(
          backgroundColor: const Color(0xFF141414),
          appBar: _buildAppBar(pocketState),
          body: Consumer<PocketState>(
        builder: (context, pocketState, child) {
          // Update TabController when members are loaded
          if (pocketState.currentMembers.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _updateTabControllerIfNeeded(pocketState);
              }
            });
          }
          
          if (pocketState.isLoadingPocket) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
              ),
            );
          }

          if (pocketState.currentPocket == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    pocketState.error ?? 'Pocket nebol nájdený',
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      pocketState.loadPocket(widget.pocketId);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E18EA),
                    ),
                    child: const Text('Skúsiť znova'),
                  ),
                ],
              ),
            );
          }

          final pocket = pocketState.currentPocket!;
          
          // Calculate current balance from transactions
          final currentBalance = _calculateCurrentBalance(pocketState.currentTransactions);
          
          // Calculate progress percent
          double? progress;
          if (pocket.targetAmount != null && pocket.targetAmount! > 0) {
            progress = (currentBalance / pocket.targetAmount!).clamp(0.0, 1.0);
          }
          
          final remaining = pocket.targetAmount != null && pocket.targetAmount! > 0
              ? (pocket.targetAmount! - currentBalance).clamp(0.0, double.infinity)
              : null;

          // Web responsive wrapper
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                children: [
                  // Summary card
                  _buildSummaryCard(
                    context,
                    pocketState,
                    pocket,
                    currentBalance,
                    progress,
                    remaining,
                  ),
                  // Tab content
                  Expanded(
                    child: Consumer<PocketState>(
                      builder: (context, pocketState, child) {
                        final isAdmin = pocketState.isCurrentUserAdmin(widget.pocketId);
                        return TabBarView(
                          controller: _tabController,
                          children: isAdmin
                              ? [
                                  _buildMembersTab(context, pocketState),
                                  _buildLedgerTab(context, pocketState),
                                  _buildAdminTab(context, pocketState),
                                ]
                              : [
                                  _buildMembersTab(context, pocketState),
                                  _buildLedgerTab(context, pocketState),
                                ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
          floatingActionButton: Consumer<PocketState>(
        builder: (context, pocketState, child) {
          final isAdmin = pocketState.isCurrentUserAdmin(widget.pocketId);
          if (!isAdmin) return const SizedBox.shrink();

          return FloatingActionButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddTransactionScreen(pocketId: widget.pocketId),
                ),
              );
            },
            backgroundColor: const Color(0xFF5E18EA),
            child: const Icon(Icons.add),
            tooltip: 'Pridať transakciu',
          );
        },
      ),
        );
      },
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    PocketState pocketState,
    pocket,
    double currentBalance,
    double? progress,
    double? remaining,
  ) {
    final isAdmin = pocketState.isCurrentUserAdmin(widget.pocketId);
    final membersCount = pocketState.currentMembers.length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pocket.description != null && pocket.description!.isNotEmpty) ...[
            Text(
              pocket.description!,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 16),
          ],
          // Stats grid
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Vybrané',
                  '${currentBalance.toStringAsFixed(2)} €',
                  const Color(0xFF10B981),
                ),
              ),
              if (pocket.targetAmount != null && pocket.targetAmount! > 0) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    'Cieľ',
                    '${pocket.targetAmount!.toStringAsFixed(2)} €',
                    const Color(0xFF9CA3AF),
                  ),
                ),
                if (remaining != null) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStatItem(
                      'Chýba',
                      '${remaining.toStringAsFixed(2)} €',
                      const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ],
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                  'Členovia',
                  '$membersCount',
                  const Color(0xFF5E18EA),
                ),
              ),
            ],
          ),
          // Progress bar
          if (progress != null && pocket.targetAmount != null) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Vybrané ${currentBalance.toStringAsFixed(2)} € z ${pocket.targetAmount!.toStringAsFixed(2)} € (${(progress * 100).toStringAsFixed(1)}%)',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: const Color(0xFF374151),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                minHeight: 10,
              ),
            ),
          ],
          // Fee config section
          if (pocket.feeConfig != null && pocket.feeConfig!.enabled) ...[
            const SizedBox(height: 16),
            const Divider(color: Color(0xFF2A2A2A)),
            const SizedBox(height: 16),
            FutureBuilder<Map<String, dynamic>>(
              future: pocketState.calculateFeeTotals(
                pocketId: widget.pocketId,
                amountPerMember: pocket.feeConfig!.amountPerMember,
                memberCount: membersCount,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                      ),
                    ),
                  );
                }
                final totals = snapshot.data ?? {
                  'totalTarget': 0.0,
                  'totalCollected': 0.0,
                  'remaining': 0.0,
                  'percent': 0.0,
                };
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Platby',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatItem(
                            'Cieľ',
                            '${totals['totalTarget'].toStringAsFixed(2)} €',
                            const Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStatItem(
                            'Vyzbierané',
                            '${totals['totalCollected'].toStringAsFixed(2)} €',
                            const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStatItem(
                            'Zostáva',
                            '${totals['remaining'].toStringAsFixed(2)} €',
                            const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Vyzbierané ${totals['totalCollected'].toStringAsFixed(2)} € z ${totals['totalTarget'].toStringAsFixed(2)} € (${(totals['percent'] * 100).toStringAsFixed(1)}%)',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: totals['percent'] as double,
                        backgroundColor: const Color(0xFF374151),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                        minHeight: 10,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
          // Setup fee config button (admin only, if not enabled)
          if (isAdmin && (pocket.feeConfig == null || !pocket.feeConfig!.enabled)) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => FeeConfigSetupScreen(
                      pocketId: widget.pocketId,
                      existingConfig: pocket.feeConfig,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.payment, size: 18),
              label: const Text('Nastaviť platbu'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
          // Invite CTA (admin only)
          if (isAdmin) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showInviteDialog(context, pocketState),
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Pozvať členov'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: const Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  void _showInviteDialog(BuildContext context, PocketState pocketState) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
        ),
      ),
    );

    // Create invite
    final inviteCode = await pocketState.createInvite(pocketId: widget.pocketId);
    
    if (!mounted) return;
    Navigator.of(context).pop(); // Close loading dialog

    if (inviteCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pocketState.error ?? 'Chyba pri vytváraní pozvánky'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      return;
    }

    // Show invite code dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Pozvánkový kód',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Zdieľaj tento kód so žiakmi, aby sa mohli pripojiť:',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A2A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF5E18EA)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SelectableText(
                    inviteCode,
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF5E18EA),
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.copy, color: Color(0xFF5E18EA)),
                    onPressed: () async {
                      try {
                        await Clipboard.setData(ClipboardData(text: inviteCode));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Kód skopírovaný'),
                              backgroundColor: Color(0xFF10B981),
                            ),
                          );
                        }
                      } catch (e) {
                        // Fallback for web
                        html.window.navigator.clipboard?.writeText(inviteCode);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Kód skopírovaný'),
                              backgroundColor: Color(0xFF10B981),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Zavrieť',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersTab(BuildContext context, PocketState pocketState) {
    if (pocketState.isLoadingMembers) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
        ),
      );
    }

    if (pocketState.currentMembers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.people_outline,
              size: 64,
              color: Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 16),
            Text(
              'Zatiaľ žiadni členovia',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                pocketState.streamMembers(widget.pocketId);
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Obnoviť'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
              ),
            ),
          ],
        ),
      );
    }

    final pocket = pocketState.currentPocket;
    final feeConfig = pocket?.feeConfig;
    final hasFeeConfig = feeConfig != null && feeConfig.enabled;

    // Filter state
    String? selectedFilter; // 'all', 'unpaid', 'partial', 'paid'
    return StatefulBuilder(
      builder: (context, setState) {
        return Column(
          children: [
            // Filter chips (only if fee config enabled)
            if (hasFeeConfig) ...[
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _buildFilterChip(
                      context,
                      'Všetci',
                      selectedFilter == null || selectedFilter == 'all',
                      () => setState(() => selectedFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      'Nezaplatené',
                      selectedFilter == 'unpaid',
                      () => setState(() => selectedFilter = 'unpaid'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      'Čiastočne',
                      selectedFilter == 'partial',
                      () => setState(() => selectedFilter = 'partial'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      'Zaplatené',
                      selectedFilter == 'paid',
                      () => setState(() => selectedFilter = 'paid'),
                    ),
                  ],
                ),
              ),
            ],
            // Members list
            Expanded(
              child: FutureBuilder<List<PocketMember>>(
                future: _getFilteredMembers(pocketState, feeConfig, selectedFilter),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                      ),
                    );
                  }
                  final filteredMembers = snapshot.data ?? [];
                  if (filteredMembers.isEmpty && selectedFilter != null && selectedFilter != 'all') {
                    return Center(
                      child: Text(
                        'Žiadni členovia pre vybraný filter',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF9CA3AF),
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredMembers.length,
                    itemBuilder: (context, index) {
                      final member = filteredMembers[index];
                      return _buildMemberCard(
                        context,
                        pocketState,
                        member,
                        feeConfig: feeConfig,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMemberCard(
    BuildContext context,
    PocketState pocketState,
    PocketMember member, {
    FeeConfig? feeConfig,
  }) {
    final isAdmin = member.role == PocketMemberRole.admin ||
        member.role == PocketMemberRole.schoolAdmin;
    
    final displayName = _getMemberDisplayName(member);
    final initials = _getMemberInitials(member);
    
    // Calculate paid/owed (legacy balance-based)
    final paid = member.balance > 0 ? member.balance : 0.0;
    final owed = member.balance < 0 ? member.balance.abs() : 0.0;

    // Fee config status (if enabled)
    final hasFeeConfig = feeConfig != null && feeConfig.enabled;
    final memberUserId = member.userId ?? member.id;

    return Card(
      color: const Color(0xFF1A1A1A),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFF5E18EA),
              radius: 24,
              child: Text(
                initials,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          displayName,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (isAdmin)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5E18EA),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Admin',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (member.email != null && member.email != displayName) ...[
                    const SizedBox(height: 4),
                    Text(
                      member.email!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (paid > 0) ...[
                        Row(
                          children: [
                            const Icon(Icons.check_circle, size: 14, color: Color(0xFF10B981)),
                            const SizedBox(width: 4),
                            Text(
                              'Zaplatil: ${paid.toStringAsFixed(2)} €',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (paid > 0 && owed > 0) ...[
                        const SizedBox(width: 16),
                      ],
                      if (owed > 0) ...[
                        Row(
                          children: [
                            const Icon(Icons.warning, size: 14, color: Color(0xFFEF4444)),
                            const SizedBox(width: 4),
                            Text(
                              'Dlhuje: ${owed.toStringAsFixed(2)} €',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFEF4444),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (paid == 0 && owed == 0) ...[
                        Text(
                          'Vyrovnané',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Action button
            if (hasFeeConfig)
              FutureBuilder<Map<String, dynamic>>(
                future: pocketState.calculateMemberFeeStatus(
                  pocketId: widget.pocketId,
                  memberId: memberUserId,
                  amountPerMember: feeConfig.amountPerMember,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(width: 80, height: 36);
                  }
                  final feeStatus = snapshot.data ?? {
                    'paid': 0.0,
                    'outstanding': feeConfig.amountPerMember,
                    'status': 'unpaid',
                  };
                  final feeOutstanding = feeStatus['outstanding'] as double;
                  final feePaid = feeStatus['paid'] as double;
                  final feeStatusStr = feeStatus['status'] as String;

                  if (feeOutstanding > 0) {
                    return ElevatedButton.icon(
                      onPressed: () => _handleFeePayMe(context, pocketState, member, feeConfig, feeOutstanding),
                      icon: const Icon(Icons.payment, size: 16),
                      label: const Text('Zaplatiť'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5E18EA),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    );
                  } else if (feePaid > 0) {
                    return Text(
                      'Zaplatené',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF10B981),
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              )
            else if (owed > 0)
              ElevatedButton.icon(
                onPressed: () => _handlePayMe(context, pocketState, member),
                icon: const Icon(Icons.payment, size: 16),
                label: const Text('Zaplať'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5E18EA),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _handleFeePayMe(
    BuildContext context,
    PocketState pocketState,
    PocketMember member,
    FeeConfig feeConfig,
    double amount,
  ) async {
    final pocket = pocketState.currentPocket;
    if (pocket == null || !mounted) return;

    final memberName = _getMemberDisplayName(member);
    final note = feeConfig.formatNote(memberName);
    final recipientName = 'Admin'; // Could be fetched from user profile

    // Generate PayMe link
    final formattedIban = feeConfig.recipientIban.replaceAll(' ', '').toUpperCase();
    final encodedAmount = amount.toStringAsFixed(2).replaceAll(',', '.');
    final encodedMsg = Uri.encodeQueryComponent(note);
    final encodedCn = Uri.encodeQueryComponent(recipientName);

    final queryParams = <String>[];
    queryParams.add('V=1');
    queryParams.add('IBAN=$formattedIban');
    queryParams.add('AM=$encodedAmount');
    queryParams.add('CC=EUR');
    queryParams.add('CN=$encodedCn');
    queryParams.add('MSG=$encodedMsg');

    final urlString = 'https://payme.sk/?${queryParams.join('&')}';

    // Try to open PayMe link
    try {
      html.window.open(urlString, '_blank');
    } catch (e) {
      // Fallback: show dialog
      if (mounted) {
        _showPayMeDialog(context, urlString, amount, recipientName);
        return;
      }
    }

    // Show confirmation dialog after opening PayMe
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 500));
      _showFeePaymentConfirmation(context, pocketState, member, amount, note);
    }
  }

  void _showFeePaymentConfirmation(
    BuildContext context,
    PocketState pocketState,
    PocketMember member,
    double amount,
    String note,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Potvrdenie platby',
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
              'Odoslal/a si platbu?',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Suma: ${amount.toStringAsFixed(2)} €',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Nie',
              style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              
              final memberUserId = member.userId ?? member.id;
              final success = await pocketState.addFeePaymentTransaction(
                pocketId: widget.pocketId,
                memberId: member.id,
                amount: amount,
                payerUserId: memberUserId,
                description: note,
                status: TransactionStatus.pending, // MVP: can be changed to confirmed
              );

              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Platba zaznamenaná'),
                    backgroundColor: Color(0xFF10B981),
                  ),
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(pocketState.error ?? 'Chyba pri zaznamenaní platby'),
                    backgroundColor: const Color(0xFFEF4444),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E18EA),
            ),
            child: const Text('Áno'),
          ),
        ],
      ),
    );
  }

  void _handlePayMe(
      BuildContext context, PocketState pocketState, PocketMember member) {
    final pocket = pocketState.currentPocket;
    if (pocket == null || !mounted) return;

    final amount = member.balance.abs();
    final iban = member.iban;
    final name = _getMemberDisplayName(member);
    final msg = 'Platba za Pocket: ${pocket.title}';

    if (iban == null || iban.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Člen nemá nastavený IBAN'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
      return;
    }

    // Generate PayMe link
    final formattedIban = iban.replaceAll(' ', '').toUpperCase();
    final encodedAmount = amount.toStringAsFixed(2).replaceAll(',', '.');
    final encodedMsg = Uri.encodeQueryComponent(msg);
    final encodedCn = Uri.encodeQueryComponent(name);

    final queryParams = <String>[];
    queryParams.add('V=1');
    queryParams.add('IBAN=$formattedIban');
    queryParams.add('AM=$encodedAmount');
    queryParams.add('CC=EUR');
    queryParams.add('CN=$encodedCn');
    queryParams.add('MSG=$encodedMsg');

    final urlString = 'https://payme.sk/?${queryParams.join('&')}';

    // Try to open PayMe link
    try {
      html.window.open(urlString, '_blank');
    } catch (e) {
      // Fallback: show dialog
      if (mounted) {
        _showPayMeDialog(context, urlString, amount, name);
      }
    }
  }

  void _showPayMeDialog(BuildContext context, String urlString, double amount, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'PayMe link',
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Suma: ${amount.toStringAsFixed(2)} €',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Príjemca: $name',
              style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 16),
            SelectableText(
              urlString,
              style: const TextStyle(color: Color(0xFF5E18EA), fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Zavrieť'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: urlString));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Link skopírovaný'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                }
              } catch (e) {
                html.window.navigator.clipboard?.writeText(urlString);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Link skopírovaný'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                }
              }
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E18EA),
            ),
            child: const Text('Skopírovať link'),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerTab(BuildContext context, PocketState pocketState) {
    if (pocketState.isLoadingTransactions) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
        ),
      );
    }

    if (pocketState.currentTransactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 16),
            Text(
              'Zatiaľ žiadne transakcie',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
      );
    }

    // Filter state
    TransactionType? selectedFilter;
    return StatefulBuilder(
      builder: (context, setState) {
        final filteredTransactions = selectedFilter == null
            ? pocketState.currentTransactions
            : pocketState.currentTransactions
                .where((tx) => tx.type == selectedFilter)
                .toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _buildFilterChip(
                    context,
                    'Všetko',
                    selectedFilter == null,
                    () => setState(() => selectedFilter = null),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    context,
                    'Záväzky',
                    selectedFilter == TransactionType.obligation,
                    () => setState(() => selectedFilter = TransactionType.obligation),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    context,
                    'Príspevky',
                    selectedFilter == TransactionType.contribution,
                    () => setState(() => selectedFilter = TransactionType.contribution),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filteredTransactions.length,
                itemBuilder: (context, index) {
                  final transaction = filteredTransactions[index];
                  return _buildTransactionCard(context, pocketState, transaction);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterChip(
      BuildContext context, String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF5E18EA) : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF5E18EA) : const Color(0xFF2A2A2A),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF9CA3AF),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, PocketState pocketState,
      PocketTransaction transaction) {
    PocketMember? member;
    try {
      member = pocketState.currentMembers.firstWhere(
        (m) => m.id == transaction.memberId,
      );
    } catch (e) {
      member = null;
    }
    
    final memberName = member != null ? _getMemberDisplayName(member) : 'Neznámy člen';

    final isObligation = transaction.type == TransactionType.obligation;
    final icon = isObligation ? Icons.remove_circle_outline : Icons.add_circle_outline;
    final color = isObligation ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    final typeLabel = isObligation ? 'Záväzok' : 'Príspevok';

    return Card(
      color: const Color(0xFF1A1A1A),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          memberName,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          typeLabel,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (transaction.description != null &&
                      transaction.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      transaction.description!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(transaction.createdAt),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${isObligation ? '-' : '+'}${transaction.amount.toStringAsFixed(2)} €',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<List<PocketMember>> _getFilteredMembers(
    PocketState pocketState,
    FeeConfig? feeConfig,
    String? selectedFilter,
  ) async {
    if (feeConfig == null || !feeConfig.enabled || selectedFilter == null || selectedFilter == 'all') {
      return pocketState.currentMembers;
    }

    final filtered = <PocketMember>[];
    for (final member in pocketState.currentMembers) {
      final memberUserId = member.userId ?? member.id;
      final status = await pocketState.calculateMemberFeeStatus(
        pocketId: widget.pocketId,
        memberId: memberUserId,
        amountPerMember: feeConfig.amountPerMember,
      );
      final statusStr = status['status'] as String;
      
      if (selectedFilter == 'unpaid' && statusStr == 'unpaid') {
        filtered.add(member);
      } else if (selectedFilter == 'partial' && statusStr == 'partial') {
        filtered.add(member);
      } else if (selectedFilter == 'paid' && statusStr == 'paid') {
        filtered.add(member);
      }
    }
    return filtered;
  }

  // Admin tab - Fee management
  Widget _buildAdminTab(BuildContext context, PocketState pocketState) {
    final pocket = pocketState.currentPocket;
    if (pocket == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
        ),
      );
    }

    final feeConfig = pocket.feeConfig;
    final hasFeeConfig = feeConfig != null && feeConfig.enabled;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Fee config section
        if (hasFeeConfig) ...[
          Card(
            color: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF2A2A2A)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Nastavenie platby',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Color(0xFF5E18EA)),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => FeeConfigSetupScreen(
                                pocketId: widget.pocketId,
                                existingConfig: feeConfig,
                              ),
                            ),
                          );
                        },
                        tooltip: 'Upraviť nastavenie',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow('Suma na člena', '${feeConfig.amountPerMember.toStringAsFixed(2)} €'),
                  _buildInfoRow('IBAN príjemcu', feeConfig.recipientIban),
                  _buildInfoRow('Šablóna poznámky', feeConfig.paymentNoteTemplate),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          Card(
            color: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF2A2A2A)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Platba nie je nastavená',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: const Color(0xFF9CA3AF),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FeeConfigSetupScreen(
                            pocketId: widget.pocketId,
                            existingConfig: feeConfig,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.payment, size: 18),
                    label: const Text('Nastaviť platbu'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E18EA),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Statistics card
        if (hasFeeConfig)
          FutureBuilder<Map<String, dynamic>>(
            future: pocketState.calculateFeeTotals(
              pocketId: widget.pocketId,
              amountPerMember: feeConfig.amountPerMember,
              memberCount: pocketState.currentMembers.length,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                    ),
                  ),
                );
              }
              final totals = snapshot.data ?? {
                'totalTarget': 0.0,
                'totalCollected': 0.0,
                'remaining': 0.0,
                'percent': 0.0,
              };

              return Card(
                color: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFF2A2A2A)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Prehľad',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatItem(
                              'Žiakov',
                              '${pocketState.currentMembers.length}',
                              const Color(0xFF5E18EA),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatItem(
                              'Cieľ',
                              '${totals['totalTarget'].toStringAsFixed(2)} €',
                              const Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatItem(
                              'Vyzbierané',
                              '${totals['totalCollected'].toStringAsFixed(2)} €',
                              const Color(0xFF10B981),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatItem(
                              'Zostáva',
                              '${totals['remaining'].toStringAsFixed(2)} €',
                              const Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${(totals['percent'] * 100).toStringAsFixed(1)}% dokončené',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF9CA3AF),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: totals['percent'] as double,
                          backgroundColor: const Color(0xFF374151),
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                          minHeight: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

        // Pending payments section
        if (hasFeeConfig) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF2A2A2A)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Čakajúce platby',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildPendingPaymentsList(context, pocketState, feeConfig),
                ],
              ),
            ),
          ),
        ],

        // All members with fee status
        if (hasFeeConfig) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF2A2A2A)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Všetci členovia',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...pocketState.currentMembers.map((member) => 
                    _buildAdminMemberRow(context, pocketState, member, feeConfig)
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF9CA3AF),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingPaymentsList(
    BuildContext context,
    PocketState pocketState,
    FeeConfig feeConfig,
  ) {
    final pendingTransactions = pocketState.currentTransactions
        .where((tx) => 
            tx.feePayment == true &&
            tx.status == TransactionStatus.pending)
        .toList();

    if (pendingTransactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'Žiadne čakajúce platby',
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF9CA3AF),
          ),
        ),
      );
    }

    return Column(
      children: pendingTransactions.map((tx) {
        PocketMember? member;
        try {
          member = pocketState.currentMembers.firstWhere(
            (m) => m.id == tx.memberId,
          );
        } catch (e) {
          member = null;
        }
        final memberName = member != null ? _getMemberDisplayName(member) : 'Neznámy člen';
        
        return Card(
          color: const Color(0xFF2A2A2A),
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(
              memberName,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  'Suma: ${tx.amount.toStringAsFixed(2)} €',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
                if (tx.description != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    tx.description!,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  _formatDate(tx.createdAt),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
            trailing: ElevatedButton(
              onPressed: () => _confirmPayment(context, pocketState, tx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: Text(
                'Potvrdiť',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAdminMemberRow(
    BuildContext context,
    PocketState pocketState,
    PocketMember member,
    FeeConfig feeConfig,
  ) {
    final memberUserId = member.userId ?? member.id;
    
    return FutureBuilder<Map<String, dynamic>>(
      future: pocketState.calculateMemberFeeStatus(
        pocketId: widget.pocketId,
        memberId: memberUserId,
        amountPerMember: feeConfig.amountPerMember,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(8.0),
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
              ),
            ),
          );
        }
        final status = snapshot.data ?? {
          'paid': 0.0,
          'outstanding': feeConfig.amountPerMember,
          'status': 'unpaid',
        };
        final paid = status['paid'] as double;
        final outstanding = status['outstanding'] as double;
        final statusStr = status['status'] as String;

        Color statusColor;
        String statusLabel;
        if (statusStr == 'paid') {
          statusColor = const Color(0xFF10B981);
          statusLabel = 'Zaplatené';
        } else if (statusStr == 'partial') {
          statusColor = const Color(0xFFFFA500);
          statusLabel = 'Čiastočne';
        } else {
          statusColor = const Color(0xFFEF4444);
          statusLabel = 'Nezaplatené';
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getMemberDisplayName(member),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: statusColor),
                          ),
                          child: Text(
                            statusLabel,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Zaplatil: ${paid.toStringAsFixed(2)} €',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF9CA3AF),
                          ),
                        ),
                        if (outstanding > 0) ...[
                          const SizedBox(width: 12),
                          Text(
                            'Zostáva: ${outstanding.toStringAsFixed(2)} €',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmPayment(
    BuildContext context,
    PocketState pocketState,
    PocketTransaction transaction,
  ) async {
    try {
      final repository = PocketRepository();
      await repository.updateTransactionStatus(
        pocketId: widget.pocketId,
        transactionId: transaction.id,
        status: TransactionStatus.confirmed,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Platba potvrdená'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
        // Reload transactions
        pocketState.streamTransactions(widget.pocketId);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chyba: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        if (diff.inMinutes == 0) {
          return 'Teraz';
        }
        return 'Pred ${diff.inMinutes} min';
      }
      return 'Pred ${diff.inHours} h';
    } else if (diff.inDays == 1) {
      return 'Včera';
    } else if (diff.inDays < 7) {
      return 'Pred ${diff.inDays} dňami';
    } else {
      return DateFormat('d.M.yyyy').format(date);
    }
  }
}
