// lib/screens/profile_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../dyslexia_app/services/app_translations.dart';
import '../dyslexia_app/services/language_notifier.dart';

// ─── Design tokens (same as GamesTabScreen) ──────────────────────────────────
const _kPrimary   = Color(0xFF5C35D4);
const _kTextDark  = Color(0xFF1A1A2E);
const _kTextMid   = Color(0xFF5A5A7A);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  bool _isEditing = false;
  final Map<String, dynamic> _profileData = {};
  String? _profileImagePath;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameCtrl      = TextEditingController();
  final TextEditingController _ageCtrl       = TextEditingController();
  final TextEditingController _genderCtrl    = TextEditingController();
  final TextEditingController _dobCtrl       = TextEditingController();
  final TextEditingController _fatherNameCtrl = TextEditingController();
  final TextEditingController _motherNameCtrl = TextEditingController();
  final TextEditingController _schoolCtrl    = TextEditingController();
  final TextEditingController _placeCtrl     = TextEditingController();
  final TextEditingController _hobbiesCtrl   = TextEditingController();

  // Dyslexia-friendly base style: generous spacing & letter-spacing
  static const TextStyle _dyslexiaBase = TextStyle(
    fontFamily: 'Roboto',
    letterSpacing: 1.4,
    wordSpacing: 3.0,
    height: 1.5,
  );

  @override
  void initState() {
    super.initState();
    _loadProfile();
    LanguageNotifier.instance.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLanguageChanged);
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _genderCtrl.dispose();
    _dobCtrl.dispose();
    _fatherNameCtrl.dispose();
    _motherNameCtrl.dispose();
    _schoolCtrl.dispose();
    _placeCtrl.dispose();
    _hobbiesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final localUser = await AuthService.getUser();
    if (localUser != null) {
      _profileData['username']     = localUser['username'];
      _profileData['display_name'] = localUser['display_name'];
    }
    final data = await AuthService.fetchProfile();
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      if (data != null) _profileData.addAll(data);
      _populateControllers();
      setState(() {
        _profileImagePath = prefs.getString('profile_image_path');
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_image_path', picked.path);
    if (mounted) setState(() => _profileImagePath = picked.path);
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Change Profile Picture',
                style: _dyslexiaBase.copyWith(
                  fontSize: 18, fontWeight: FontWeight.bold, color: _kTextDark,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _imageSourceOption(
                      icon: Icons.photo_library_rounded,
                      label: 'Gallery',
                      color: _kPrimary,
                      onTap: () {
                        Navigator.pop(context);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _imageSourceOption(
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera',
                      color: const Color(0xFF00897B),
                      onTap: () {
                        Navigator.pop(context);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageSourceOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: _dyslexiaBase.copyWith(
                fontSize: 15, fontWeight: FontWeight.bold, color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _populateControllers() {
    _nameCtrl.text       = _profileData['username'] ?? _profileData['display_name'] ?? '';
    _ageCtrl.text        = _profileData['age'] ?? '';
    _genderCtrl.text     = _profileData['gender'] ?? '';
    _dobCtrl.text        = _profileData['dob'] ?? '';
    _fatherNameCtrl.text = _profileData['father_name'] ?? '';
    _motherNameCtrl.text = _profileData['mother_name'] ?? '';
    _schoolCtrl.text     = _profileData['school'] ?? '';
    _placeCtrl.text      = _profileData['place'] ?? '';
    _hobbiesCtrl.text    = _profileData['hobbies'] ?? '';
  }

  void _toggleEdit() {
    setState(() {
      _isEditing = !_isEditing;
      if (!_isEditing) _populateControllers();
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final updatedData = {
      "display_name": _nameCtrl.text.trim(),
      "age":          _ageCtrl.text.trim(),
      "gender":       _genderCtrl.text.trim(),
      "dob":          _dobCtrl.text.trim(),
      "father_name":  _fatherNameCtrl.text.trim(),
      "mother_name":  _motherNameCtrl.text.trim(),
      "school":       _schoolCtrl.text.trim(),
      "place":        _placeCtrl.text.trim(),
      "hobbies":      _hobbiesCtrl.text.trim(),
    };

    final success = await AuthService.updateProfile(updatedData);
    if (mounted) {
      if (success) {
        _profileData.addAll(updatedData);
        _isEditing = false;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppTranslations.t('profile_updated_success'),
              style: _dyslexiaBase.copyWith(fontSize: 16, color: Colors.white)),
          backgroundColor: const Color(0xFF00897B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppTranslations.t('profile_update_failed'),
              style: _dyslexiaBase.copyWith(fontSize: 16, color: Colors.white)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate() async {
    if (!_isEditing) return;
    DateTime initialDate = DateTime.now();
    if (_dobCtrl.text.isNotEmpty) {
      try { initialDate = DateFormat('yyyy-MM-dd').parse(_dobCtrl.text); } catch (_) {}
    }
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(
            primary: _kPrimary,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: _kTextDark,
          ),
        ),
        child: child!,
      ),
    );
    if (pickedDate != null) {
      setState(() => _dobCtrl.text = DateFormat('yyyy-MM-dd').format(pickedDate));
    }
  }

  void _logout() async {
    await AuthService.logout();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF3F0FF),
        body: Center(
          child: CircularProgressIndicator(color: _kPrimary, strokeWidth: 3),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    _buildAvatarCard(),
                    const SizedBox(height: 24),
                    _buildSectionCard(
                      gradient: const [Color(0xFF5C35D4), Color(0xFF7C5CE6)],
                      icon: Icons.person_rounded,
                      title: AppTranslations.t('profile_personal_details'),
                      children: [
                        _buildField(
                          label: AppTranslations.t('profile_full_name'),
                          controller: _nameCtrl,
                          icon: Icons.badge_rounded,
                          mandatory: true,
                        ),
                        _buildField(
                          label: AppTranslations.t('profile_dob'),
                          controller: _dobCtrl,
                          icon: Icons.calendar_month_rounded,
                          readOnly: true,
                          onTap: _selectDate,
                        ),
                        Row(children: [
                          Expanded(
                            child: _buildField(
                              label: AppTranslations.t('profile_age'),
                              controller: _ageCtrl,
                              icon: Icons.cake_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildField(
                              label: AppTranslations.t('profile_gender'),
                              controller: _genderCtrl,
                              icon: Icons.wc_rounded,
                            ),
                          ),
                        ]),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildSectionCard(
                      gradient: const [Color(0xFF00897B), Color(0xFF26A69A)],
                      icon: Icons.family_restroom_rounded,
                      title: AppTranslations.t('profile_family_contact'),
                      children: [
                        _buildField(
                          label: AppTranslations.t('profile_father_name'),
                          controller: _fatherNameCtrl,
                          icon: Icons.face_rounded,
                        ),
                        _buildField(
                          label: AppTranslations.t('profile_mother_name'),
                          controller: _motherNameCtrl,
                          icon: Icons.face_3_rounded,
                        ),
                        _buildField(
                          label: AppTranslations.t('profile_location'),
                          controller: _placeCtrl,
                          icon: Icons.home_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildSectionCard(
                      gradient: const [Color(0xFFE65100), Color(0xFFFB8C00)],
                      icon: Icons.school_rounded,
                      title: AppTranslations.t('profile_education_interests'),
                      children: [
                        _buildField(
                          label: AppTranslations.t('profile_school'),
                          controller: _schoolCtrl,
                          icon: Icons.account_balance_rounded,
                        ),
                        _buildField(
                          label: AppTranslations.t('profile_hobbies'),
                          controller: _hobbiesCtrl,
                          icon: Icons.palette_rounded,
                          maxLines: 2,
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    if (_isEditing) _buildSaveButton(),
                    if (_isEditing) const SizedBox(height: 14),
                    _buildLogoutButton(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header (matches GamesTabScreen header style) ─────────────────────────

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF3B1FA0), Color(0xFF7C5CE6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Small dot accent (same as games header)
                  Container(
                    width: 7, height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFB39DDB),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppTranslations.t('student_profile').toUpperCase(),
                    style: _dyslexiaBase.copyWith(
                      color: const Color(0xFFD1C4E9),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const Spacer(),
                  // Edit / Cancel button
                  _buildHeaderIconBtn(
                    icon: _isEditing ? Icons.close_rounded : Icons.edit_rounded,
                    color: _isEditing ? Colors.redAccent.shade100 : const Color(0xFFCBB8FF),
                    onTap: _toggleEdit,
                    tooltip: _isEditing
                        ? AppTranslations.t('profile_cancel_tooltip')
                        : AppTranslations.t('profile_edit_tooltip'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                AppTranslations.t('student_profile'),
                style: _dyslexiaBase.copyWith(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? AppTranslations.t('profile_edit_tooltip')
                    : AppTranslations.t('profile_active_record'),
                style: _dyslexiaBase.copyWith(
                  color: const Color(0xFFCBB8FF),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderIconBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }

  // ─── Avatar card ──────────────────────────────────────────────────────────

  Widget _buildAvatarCard() {
    final name = _nameCtrl.text.isNotEmpty
        ? _nameCtrl.text
        : AppTranslations.t('profile_unknown_student');
    final username = _profileData['username'] != null
        ? '@${_profileData['username']}'
        : 'Student';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      child: Column(
        children: [
          // Avatar with gradient ring + camera button
          GestureDetector(
            onTap: _showImageSourceSheet,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5C35D4), Color(0xFF7C5CE6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _kPrimary.withValues(alpha: 0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: const Color(0xFFEDE7FF),
                    backgroundImage: _profileImagePath != null
                        ? FileImage(File(_profileImagePath!))
                        : null,
                    child: _profileImagePath == null
                        ? const Icon(Icons.person_rounded, size: 54, color: _kPrimary)
                        : null,
                  ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _kPrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: _kPrimary.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: _dyslexiaBase.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            username,
            style: _dyslexiaBase.copyWith(fontSize: 14, color: _kTextMid),
          ),
          const SizedBox(height: 12),
          // Active badge (same style as games disability badge)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00897B), Color(0xFF26A69A)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              AppTranslations.t('profile_active_record'),
              style: _dyslexiaBase.copyWith(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section card (same card style as game cards) ─────────────────────────

  Widget _buildSectionCard({
    required List<Color> gradient,
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: gradient.first.withValues(alpha: 0.15), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header strip (gradient, like the left panel on game cards)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: _dyslexiaBase.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          // Fields
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (int i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    Divider(height: 1, color: Colors.grey.shade100, thickness: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Individual form field ────────────────────────────────────────────────

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool mandatory = false,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: controller,
        enabled: _isEditing,
        readOnly: readOnly,
        onTap: onTap,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: _dyslexiaBase.copyWith(
          fontSize: 17,
          color: _isEditing ? _kTextDark : _kTextMid,
          fontWeight: _isEditing ? FontWeight.w500 : FontWeight.w600,
        ),
        validator: mandatory
            ? (val) => (val == null || val.trim().isEmpty)
                ? AppTranslations.t('profile_required')
                : null
            : null,
        decoration: InputDecoration(
          labelText: mandatory ? '$label *' : label,
          labelStyle: _dyslexiaBase.copyWith(
            fontSize: 14,
            color: _isEditing ? _kPrimary.withValues(alpha: 0.7) : Colors.grey.shade500,
          ),
          prefixIcon: Icon(
            icon,
            color: _isEditing ? _kPrimary.withValues(alpha: 0.8) : Colors.grey.shade400,
            size: 22,
          ),
          filled: true,
          fillColor: _isEditing
              ? const Color(0xFFF3F0FF)
              : Colors.grey.shade50,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _kPrimary.withValues(alpha: 0.3), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _kPrimary, width: 2),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          errorStyle: _dyslexiaBase.copyWith(fontSize: 13, color: Colors.redAccent),
        ),
      ),
    );
  }

  // ─── Action buttons ───────────────────────────────────────────────────────

  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _saveProfile,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF5C35D4), Color(0xFF7C5CE6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _kPrimary.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            Text(
              AppTranslations.t('profile_save_changes'),
              style: _dyslexiaBase.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: _logout,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.redAccent.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 22),
            const SizedBox(width: 10),
            Text(
              AppTranslations.t('profile_logout_tooltip'),
              style: _dyslexiaBase.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
