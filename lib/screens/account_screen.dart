import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:html' as html;
import 'dart:convert';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../providers/app_state.dart';
import '../repositories/school_repository.dart';
import '../models/school.dart';
import 'connect_school_screen.dart';
import 'register_school_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _ibanController = TextEditingController();
  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  
  // Cache for school future to prevent infinite rebuilds
  String? _cachedSchoolId;
  Future<School?>? _cachedSchoolFuture;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _ibanController.dispose();
    _cachedSchoolFuture = null; // Clear cache
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: context.read<AuthService>().authStateChanges,
      builder: (context, snapshot) {
        final user = snapshot.data;
        
        if (user != null) {
          // User is signed in - show profile
          return _buildProfileView(user);
        } else {
          // User is not signed in - show auth forms
          return _buildAuthView();
        }
      },
    );
  }

  Widget _buildAuthView() {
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
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
                const SizedBox(height: 40),
                Text(
                  _isLoginMode ? 'Prihlásenie' : 'Registrácia',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _isLoginMode
                      ? 'Vitaj späť v GroupPocket'
                      : 'Vytvor si účet v GroupPocket',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF9CA3AF),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                
                // Email field
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'E-mail',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: 'zadaj@email.com',
                    hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                    filled: true,
                    fillColor: const Color(0xFF1A1A1A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF929292)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF5E18EA), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Name and IBAN fields (only for registration)
                if (!_isLoginMode) ...[
                  TextField(
                    controller: _nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Celé meno',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      hintText: 'Ján Novák',
                      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                      filled: true,
                      fillColor: const Color(0xFF1A1A1A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF929292)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF929292)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF5E18EA), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _ibanController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'IBAN',
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      hintText: 'IBAN',
                      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                      filled: true,
                      fillColor: const Color(0xFF1A1A1A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF929292)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF929292)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF5E18EA), width: 2),
                      ),
                    ),
                    onChanged: (value) {
                      // Automaticky formátuj IBAN (odstráň medzery a zmeň na uppercase)
                      final formatted = value.replaceAll(' ', '').toUpperCase();
                      if (formatted != value) {
                        _ibanController.value = TextEditingValue(
                          text: formatted,
                          selection: TextSelection.collapsed(offset: formatted.length),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                
                // Password field
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Heslo',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: _isLoginMode ? 'Zadaj heslo' : 'Min. 6 znakov',
                    hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                    filled: true,
                    fillColor: const Color(0xFF1A1A1A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF929292)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF5E18EA), width: 2),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility : Icons.visibility_off,
                        color: const Color(0xFF9CA3AF),
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
          ),
        ),
        const SizedBox(height: 8),
                
                // Forgot password (only for login)
                if (_isLoginMode)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading ? null : _handleForgotPassword,
                      child: Text(
                        'Zabudol si heslo?',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF5E18EA),
            fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                
                // Submit button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleEmailPasswordAuth,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E18EA),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            _isLoginMode ? 'Prihlásiť sa' : 'Registrovať sa',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Divider
                Row(
      children: [
                    const Expanded(child: Divider(color: Color(0xFF929292))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'alebo',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF9CA3AF),
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider(color: Color(0xFF929292))),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Google Sign In button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : _handleGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF929292)),
      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
        children: [
                        Image.asset(
                          'assets/icons/google.png',
                          height: 20,
                          errorBuilder: (context, error, stackTrace) {
                            return const Text(
                              'G',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
              ),
              const SizedBox(width: 12),
              Text(
                          'Pokračovať cez Google',
                          style: GoogleFonts.poppins(
                  fontSize: 16,
                            fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Toggle between login and register
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isLoginMode
                          ? 'Nemáš ešte účet? '
                          : 'Už máš účet? ',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF9CA3AF),
              fontSize: 14,
                      ),
                    ),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              setState(() {
                                _isLoginMode = !_isLoginMode;
                                _passwordController.clear();
                              });
                            },
                      child: Text(
                        _isLoginMode ? 'Registrovať sa' : 'Prihlásiť sa',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF5E18EA),
              fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
            ),
          ),
        ],
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildProfileView(user) {
    // Načítaj údaje z Firestore pri zobrazení profilu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserDataFromFirestore(user);
    });
    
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
            const SizedBox(height: 40),
            Text(
              'Profil',
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
            const SizedBox(height: 24),
        
            // User info card
        Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
              ),
              child: FutureBuilder<Map<String, dynamic>?>(
                future: _getUserDataForDisplay(user),
                builder: (context, snapshot) {
                  String? fullName;
                  String? iban;
                  
                  if (snapshot.hasData && snapshot.data != null) {
                    fullName = snapshot.data!['fullName'] as String?;
                    iban = snapshot.data!['iban'] as String?;
                  }
                  
                  // Fallback na globálne údaje
                  if (fullName == null || iban == null) {
                    try {
                      final appState = context.read<AppState>();
                      fullName = fullName ?? appState.userFullName;
                      iban = iban ?? appState.userIban;
                    } catch (e) {
                      print('Error reading user data from global variables: $e');
                    }
                  }
                  
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: const Color(0xFF5E18EA),
                            child: Text(
                              ((fullName?.isNotEmpty == true 
                                      ? fullName![0]
                                      : user.displayName?.isNotEmpty == true
                                          ? user.displayName![0]
                                          : user.email![0]))
                                  .toUpperCase(),
                              style: const TextStyle(
                  color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fullName ?? user.displayName ?? 'Používateľ',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                        color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.email ?? '',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: const Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
        ),
                        ],
                      ),
                      // Zobraz IBAN ak existuje
                      if (fullName != null || iban != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (fullName != null && fullName.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
                                      const Text('👤 ', style: TextStyle(fontSize: 16)),
                                      Expanded(
                                        child: Text(
                                          fullName,
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: const Color(0xFF9CA3AF),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (iban != null && iban.isNotEmpty)
                                Row(
                                  children: [
                                    const Text('💳 ', style: TextStyle(fontSize: 16)),
                                    Expanded(
                                      child: Text(
                                        iban,
                                        style: GoogleFonts.poppins(
                  fontSize: 14,
                                          color: const Color(0xFF9CA3AF),
                                        ),
                ),
                                    ),
                                  ],
              ),
            ],
          ),
        ),
      ],
    );
                },
              ),
            ),
            const SizedBox(height: 32),
            
            // School section
            _buildSchoolSection(user),
            
            const SizedBox(height: 32),
            
            // Account actions
            _buildProfileActionItem(
              icon: Icons.edit_outlined,
              title: 'Upraviť profil',
              onTap: () => _showEditProfileDialog(user),
            ),
            _buildProfileActionItem(
              icon: Icons.lock_outline,
              title: 'Zmeniť heslo',
              onTap: () => _showChangePasswordDialog(),
            ),
            _buildProfileActionItem(
              icon: Icons.logout,
              title: 'Odhlásiť sa',
              isDanger: true,
              onTap: _handleSignOut,
        ),
        const SizedBox(height: 16),
            _buildProfileActionItem(
              icon: Icons.delete_outline,
              title: 'Zmazať účet',
              isDanger: true,
              onTap: () => _showDeleteAccountDialog(),
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSchoolSection(user) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _getUserDataForDisplay(user),
      builder: (context, snapshot) {
        String? schoolId;
        DateTime? verifiedAt;
        
        if (snapshot.hasData && snapshot.data != null) {
          schoolId = snapshot.data!['schoolId'] as String?;
          final verifiedAtTimestamp = snapshot.data!['schoolCodeVerifiedAt'];
          if (verifiedAtTimestamp != null) {
            verifiedAt = (verifiedAtTimestamp as Timestamp).toDate();
          }
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.school, color: Color(0xFF5E18EA), size: 24),
                  const SizedBox(width: 12),
                  Text(
                    'Škola',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (schoolId == null) ...[
                Text(
                  'Nie si pripojený k žiadnej škole',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ConnectSchoolScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.link, size: 18),
                        label: const Text('Pripojiť školu'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF5E18EA)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegisterSchoolScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Vytvoriť školu'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF5E18EA)),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                FutureBuilder<School?>(
                  future: _getSchoolFuture(schoolId),
                  builder: (context, schoolSnapshot) {
                    if (schoolSnapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5E18EA)),
                        ),
                      );
                    }

                    final school = schoolSnapshot.data;
                    if (school == null) {
                      return Text(
                        'Škola nebola nájdená',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF9CA3AF),
                        ),
                      );
                    }

                    // Check if user is admin (created the school)
                    final authService = context.read<AuthService>();
                    final userId = authService.currentUser?.uid;
                    final isAdmin = school.createdBy == userId;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          school.name,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        if (school.city != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            school.city!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                        if (verifiedAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Pripojený: ${_formatSchoolDate(verifiedAt)}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                        // Show school code if user is admin (created the school)
                        if (isAdmin) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF5E18EA), width: 1),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Kód školy',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: const Color(0xFF9CA3AF),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      SelectableText(
                                        school.code,
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF5E18EA),
                                          letterSpacing: 2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy, color: Color(0xFF5E18EA)),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: school.code));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Kód skopírovaný'),
                                        backgroundColor: Color(0xFF10B981),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ConnectSchoolScreen(),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF5E18EA)),
                          ),
                          child: Text(
                            'Spravovať',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: const Color(0xFF5E18EA),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _formatSchoolDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }

  Widget _buildProfileActionItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDanger = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
                Icon(
                  icon,
                  color: isDanger ? const Color(0xFFEF4444) : const Color(0xFF5E18EA),
                  size: 24,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: isDanger ? const Color(0xFFEF4444) : Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: isDanger ? const Color(0xFFEF4444) : const Color(0xFF9CA3AF),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleEmailPasswordAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    print('DEBUG AccountScreen: Starting auth process');
    print('DEBUG AccountScreen: isLoginMode=$_isLoginMode');
    print('DEBUG AccountScreen: email=${email.isNotEmpty ? "${email.substring(0, email.indexOf('@') > 0 ? email.indexOf('@') : email.length)}@***" : "empty"}');
    print('DEBUG AccountScreen: password length=${password.length}');
    print('DEBUG AccountScreen: name=$name');

    if (email.isEmpty) {
      _showError('Zadaj e-mail');
      return;
    }

    if (password.isEmpty) {
      _showError('Zadaj heslo');
      return;
    }

    if (!_isLoginMode) {
      if (name.isEmpty) {
        _showError('Zadaj celé meno');
        return;
      }
      
      final iban = _ibanController.text.replaceAll(' ', '').toUpperCase();
      if (iban.isEmpty) {
        _showError('Zadaj IBAN');
        return;
      }
      
      if (!iban.startsWith('SK') || iban.length < 24) {
        _showError('Zadaj platný slovenský IBAN (začína sa na SK, min. 24 znakov)');
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final authService = context.read<AuthService>();
      AuthResult result;

      if (_isLoginMode) {
        print('DEBUG AccountScreen: Attempting sign in');
        result = await authService.signInWithEmailPassword(
          email: email,
          password: password,
        );
      } else {
        print('DEBUG AccountScreen: Attempting sign up');
        result = await authService.signUpWithEmailPassword(
          email: email,
          password: password,
          displayName: name,
        );
      }

      setState(() => _isLoading = false);

      print('DEBUG AccountScreen: Result success=${result.success}');
      print('DEBUG AccountScreen: Result error=${result.error}');

      if (result.success) {
        // Pri registrácii ulož IBAN a celé meno pomocou centralizovanej metódy
        // CENTRALIZOVANÁ METÓDA: automaticky uloží do Firestore ak je prihlásený
        if (!_isLoginMode && result.user != null) {
          final iban = _ibanController.text.replaceAll(' ', '').toUpperCase();
          final fullName = name;
          
          // NASTAV GLOBÁLNE ÚDAJE (centralizovaná metóda automaticky uloží do Firestore)
          try {
            final appState = context.read<AppState>();
            await appState.setUserData(fullName: fullName, iban: iban);
            print('DEBUG AccountScreen: User data saved (centralized method handles Firestore)');
          } catch (e) {
            print('ERROR AccountScreen: Failed to save user data: $e');
          }
        } else if (_isLoginMode && result.user != null) {
          // Pri prihlásení načítaj údaje z Firestore pomocou centralizovanej metódy
          try {
            final appState = context.read<AppState>();
            await appState.loadUserDataFromFirestore();
            print('DEBUG AccountScreen: User data loaded from Firestore (if available)');
          } catch (e) {
            print('ERROR AccountScreen: Failed to load user data: $e');
          }
        }
        
        _showSuccess(_isLoginMode ? 'Úspešne si sa prihlásil!' : 'Úspešne si sa registroval!');
        _passwordController.clear();
        _nameController.clear();
        if (!_isLoginMode) {
          _ibanController.clear();
        }
      } else {
        print('DEBUG AccountScreen: Showing error: ${result.error}');
        _showError(result.error ?? 'Nastala chyba');
      }
    } catch (e, stackTrace) {
      setState(() => _isLoading = false);
      print('DEBUG AccountScreen: Exception caught: $e');
      print('DEBUG AccountScreen: Stack trace: $stackTrace');
      _showError('Neočakávaná chyba: $e');
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);

    final authService = context.read<AuthService>();
    final result = await authService.signInWithGoogle();

    setState(() => _isLoading = false);

    if (result.success && result.user != null && mounted) {
      // CENTRALIZOVANÁ METÓDA: Načítaj údaje z Firestore pomocou AppState
      final appState = context.read<AppState>();
      final hasUserData = await appState.loadUserDataFromFirestore();
      
      print('DEBUG AccountScreen: Final hasUserData=$hasUserData');
      
      if (!hasUserData) {
        // Ak nemá údaje, spýtaj sa na IBAN a celé meno
        await _askForGoogleUserDetails(result.user!);
      } else {
        _showSuccess('Úspešne si sa prihlásil cez Google!');
      }
    } else {
      _showError(result.error ?? 'Chyba pri prihlásení cez Google');
    }
  }

  Future<void> _askForGoogleUserDetails(user) async {
    final nameController = TextEditingController(text: user.displayName ?? '');
    final ibanController = TextEditingController();
    
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: Text(
              'Doplň svoje údaje',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
            children: [
                const Text(
                  'Pre použitie aplikácie potrebujeme tvoje celé meno a IBAN.',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Celé meno',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    filled: true,
                    fillColor: Color(0xFF141414),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF5E18EA), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'IBAN',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: 'IBAN',
                    hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                    filled: true,
                    fillColor: const Color(0xFF141414),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF5E18EA), width: 2),
                    ),
                    errorText: error,
                  ),
                  onChanged: (value) {
                    // Automaticky formátuj IBAN
                    final formatted = value.replaceAll(' ', '').toUpperCase();
                    if (formatted != value) {
                      ibanController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(offset: formatted.length),
                      );
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  // Odhlásiť používateľa ak zruší
                  context.read<AuthService>().signOut();
                  Navigator.pop(context);
                },
                child: Text(
                  'Zrušiť',
                  style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final iban = ibanController.text.replaceAll(' ', '').toUpperCase();
                  
                  // Validácia
                  if (name.isEmpty || name.length < 3) {
                    setState(() => error = 'Zadaj celé meno (min. 3 znaky)');
                    return;
                  }
                  
                  if (!iban.startsWith('SK') || iban.length < 24) {
                    setState(() => error = 'Zadaj platný slovenský IBAN');
                    return;
                  }
                  
                  // CENTRALIZOVANÁ METÓDA: automaticky uloží do Firestore ak je prihlásený
                  try {
                    final appState = context.read<AppState>();
                    await appState.setUserData(fullName: name, iban: iban);
                    
                    // Aktualizuj display name v Firebase Auth
                    if (user.displayName != name) {
                      await context.read<AuthService>().updateDisplayName(name);
                    }
                  } catch (e) {
                    print('Error saving Google user data: $e');
                  }
                  
                  if (mounted) {
                    Navigator.pop(context);
                    _showSuccess('Úspešne si sa prihlásil cez Google!');
                  }
                },
                child: Text(
                  'Uložiť',
                  style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Odhlásiť sa',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: Text(
          'Naozaj sa chceš odhlásiť?',
          style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
        child: Text(
              'Zrušiť',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Odhlásiť',
              style: GoogleFonts.poppins(color: const Color(0xFFEF4444)),
                ),
              ),
            ],
          ),
    );

    if (confirm == true && mounted) {
      // Vymaž údaje PRED odhlásením, aby sa UI aktualizovalo okamžite
      final appState = context.read<AppState>();
      appState.resetQuickSplitAfterLogout();
      appState.clearUserData();
      
      // Teraz odhlás používateľa
      await context.read<AuthService>().signOut();
      
      if (mounted) {
        _showSuccess('Úspešne si sa odhlásil');
        // Force refresh UI
        setState(() {});
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    final emailController = TextEditingController(
      text: _emailController.text,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Reset hesla',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'E-mail',
            labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            filled: true,
            fillColor: const Color(0xFF141414),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF929292)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF929292)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF5E18EA), width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Zrušiť',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Odoslať',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );

    if (result == true && emailController.text.trim().isNotEmpty && mounted) {
      final authService = context.read<AuthService>();
      final resetResult = await authService.resetPassword(emailController.text);
      if (mounted) {
        _showMessage(resetResult.success
            ? (resetResult.message ?? 'E-mail bol odoslaný')
            : (resetResult.error ?? 'Chyba'));
      }
    }
  }

  Future<void> _showEditProfileDialog(user) async {
    // Načítaj aktuálne údaje najprv z Firestore, potom z localStorage
    String? currentName;
    String? currentIban;
    
    // Skús načítať z Firestore
    try {
      final firebaseService = FirebaseService();
      final firestoreData = await firebaseService.getUserProfileFromFirestore(user.uid);
      if (firestoreData != null) {
        currentName = firestoreData['fullName'] as String?;
        currentIban = firestoreData['iban'] as String?;
      }
    } catch (e) {
      print('ERROR AccountScreen: Failed to load from Firestore in edit dialog: $e');
    }
    
    // Fallback na globálne údaje ak Firestore nemá údaje
    if (currentName == null || currentIban == null) {
      try {
        final appState = context.read<AppState>();
        currentName = currentName ?? appState.userFullName;
        currentIban = currentIban ?? appState.userIban;
      } catch (e) {
        print('ERROR AccountScreen: Failed to load from global variables: $e');
      }
    }
    
    // Finálny fallback
    currentName = currentName ?? user.displayName ?? '';
    currentIban = currentIban ?? '';
    
    final nameController = TextEditingController(text: currentName);
    final ibanController = TextEditingController(text: currentIban);
    
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
            title: Text(
              'Upraviť profil',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Celé meno',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    filled: true,
                    fillColor: Color(0xFF141414),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF5E18EA), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'IBAN',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: 'IBAN',
                    hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                    filled: true,
                    fillColor: const Color(0xFF141414),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: Color(0xFF5E18EA), width: 2),
                    ),
                    errorText: error,
                  ),
                  onChanged: (value) {
                    // Automaticky formátuj IBAN
                    final formatted = value.replaceAll(' ', '').toUpperCase();
                    if (formatted != value) {
                      ibanController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(offset: formatted.length),
                      );
                    }
                  },
                ),
              ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, {'action': 'delete'}),
            child: Text(
              'Zmazať údaje',
              style: GoogleFonts.poppins(color: const Color(0xFFEF4444)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
                child: Text(
              'Zrušiť',
                  style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () {
                  final name = nameController.text.trim();
                  final iban = ibanController.text.replaceAll(' ', '').toUpperCase();
                  
                  // Validácia
                  if (name.isEmpty || name.length < 3) {
                    setState(() => error = 'Zadaj celé meno (min. 3 znaky)');
                    return;
                  }
                  
                  if (!iban.startsWith('SK') || iban.length < 24) {
                    setState(() => error = 'Zadaj platný slovenský IBAN');
                    return;
                  }
                  
                  Navigator.pop(context, {'action': 'save', 'name': name, 'iban': iban});
                },
                child: Text(
                  'Uložiť',
                  style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
      },
    );

    if (result != null && mounted) {
      final action = result['action'] as String?;
      
      if (action == 'delete') {
        // Zmazať údaje
        setState(() => _isLoading = true);
        
        try {
          // VYMAŽ GLOBÁLNE ÚDAJE OKAMŽITE
          final appState = context.read<AppState>();
          appState.clearUserData();
          
          // Vymaž z Firestore (ak je prihlásený)
          try {
            final firebaseService = FirebaseService();
            await firebaseService.updateUserProfile(user.uid, {
              'fullName': null,
              'iban': null,
              'email': user.email,
            });
            print('DEBUG AccountScreen: User data deleted from Firestore');
          } catch (e) {
            print('ERROR AccountScreen: Failed to delete from Firestore: $e');
          }
          
          // Reset QuickSplit údaje
          if (appState.participants.isNotEmpty) {
            final firstParticipant = appState.participants[0];
            if (firstParticipant.name != 'Tvorca Quicksplitu') {
              firstParticipant.name = 'Tvorca Quicksplitu';
              firstParticipant.nickname = 'Tvorca Quicksplitu';
              firstParticipant.authLevel = AuthLevel.anonymous;
              firstParticipant.iban = null;
              firstParticipant.fullName = null;
            }
          }
          appState.setCurrentUserName(null);
          if (appState.payer != 'Tvorca Quicksplitu') {
            appState.setPayer('Tvorca Quicksplitu');
          }
          appState.setPayee(iban: '', name: '');
          appState.notifyListeners();
          print('DEBUG AccountScreen: User data and QuickSplit reset');
          
          if (mounted) {
            setState(() => _isLoading = false);
            _showSuccess('Údaje boli zmazané');
            setState(() {}); // Refresh UI
          }
        } catch (e) {
          if (mounted) {
            setState(() => _isLoading = false);
            _showError('Chyba pri mazaní: $e');
          }
        }
      } else if (action == 'save') {
        // Uložiť údaje
        final name = result['name'] ?? '';
        final iban = result['iban'] ?? '';
        
        setState(() => _isLoading = true);
        
        try {
          // Aktualizuj display name v Firebase Auth
          if (name.isNotEmpty && name != user.displayName) {
            final authService = context.read<AuthService>();
            await authService.updateDisplayName(name);
          }
          
          // CENTRALIZOVANÁ METÓDA: automaticky uloží do Firestore ak je prihlásený
          try {
            final appState = context.read<AppState>();
            await appState.setUserData(fullName: name, iban: iban);
            print('DEBUG AccountScreen: User data saved (centralized method handles Firestore)');
          } catch (e) {
            print('ERROR AccountScreen: Failed to save user data: $e');
          }
          
          if (mounted) {
            setState(() => _isLoading = false);
            _showSuccess('Profil bol aktualizovaný');
            setState(() {}); // Refresh UI
          }
        } catch (e) {
          if (mounted) {
            setState(() => _isLoading = false);
            _showError('Chyba pri aktualizácii: $e');
          }
        }
      }
    }
  }

  Future<Map<String, dynamic>?> _getUserDataForDisplay(user) async {
    // Load from Firestore directly to get schoolId
    try {
      final firebaseService = context.read<FirebaseService>();
      final profile = await firebaseService.getUserProfileFromFirestore(user.uid);
      
      if (profile != null) {
        // Also load payment data from AppState
        final appState = context.read<AppState>();
        await appState.loadUserDataFromFirestore();
        
        return {
          'fullName': appState.userFullName ?? profile['fullName'] as String?,
          'iban': appState.userIban ?? profile['iban'] as String?,
          'schoolId': profile['schoolId'] as String?,
          'schoolCodeVerifiedAt': profile['schoolCodeVerifiedAt'],
        };
      }
    } catch (e) {
      print('Error loading user profile: $e');
    }
    
    // Fallback na globálne údaje (ak sú lokálne uložené)
    final appState = context.read<AppState>();
    if (appState.hasUserPaymentData) {
      return {
        'fullName': appState.userFullName,
        'iban': appState.userIban,
        'schoolId': null,
        'schoolCodeVerifiedAt': null,
      };
    }
    
    return null;
  }
  
  // Get school future with caching to prevent infinite rebuilds
  Future<School?> _getSchoolFuture(String schoolId) {
    // If schoolId changed or future doesn't exist, create new future
    if (_cachedSchoolId != schoolId || _cachedSchoolFuture == null) {
      _cachedSchoolId = schoolId;
      _cachedSchoolFuture = context.read<SchoolRepository>().getSchool(schoolId);
    }
    return _cachedSchoolFuture!;
  }
  
  void _loadUserDataFromFirestore(user) async {
    // CENTRALIZOVANÁ METÓDA: Načítaj údaje z Firestore pomocou AppState
    final appState = context.read<AppState>();
    final loaded = await appState.loadUserDataFromFirestore();
    
    if (loaded && mounted) {
      // Aktualizuj UI
      setState(() {});
    }
  }
  
  Future<void> _showChangePasswordDialog() async {
    final passwordController = TextEditingController();
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Zmeniť heslo',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: Text(
          'Na zmenu hesla ti pošleme e-mail s inštrukciami.',
          style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Zrušiť',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _handleForgotPassword();
            },
            child: Text(
              'Pokračovať',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }
  
  Future<void> _showDeleteAccountDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Zmazať účet',
          style: GoogleFonts.poppins(color: const Color(0xFFEF4444)),
        ),
        content: Text(
          'Naozaj chceš zmazať účet? Táto akcia je nevratná a všetky tvoje dáta budú natrvalo vymazané.',
          style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Zrušiť',
              style: GoogleFonts.poppins(color: const Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Zmazať',
              style: GoogleFonts.poppins(color: const Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final authService = context.read<AuthService>();
      final result = await authService.deleteAccount();
      if (mounted) {
        if (result.success) {
          _showSuccess('Účet bol úspešne zmazaný');
        } else {
          _showError(result.error ?? 'Chyba pri mazaní účtu');
        }
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF5E18EA),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
