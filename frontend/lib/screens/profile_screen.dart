// lib/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  bool _isEditing = false;
  Map<String, dynamic> _profileData = {};

  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _ageCtrl = TextEditingController();
  final TextEditingController _genderCtrl = TextEditingController();
  final TextEditingController _dobCtrl = TextEditingController();
  final TextEditingController _fatherNameCtrl = TextEditingController();
  final TextEditingController _motherNameCtrl = TextEditingController();
  final TextEditingController _schoolCtrl = TextEditingController();
  final TextEditingController _placeCtrl = TextEditingController();
  final TextEditingController _hobbiesCtrl = TextEditingController();

  final TextStyle _baseTextStyle = const TextStyle(
    fontFamily: 'Roboto',
    letterSpacing: 1.2,
    wordSpacing: 2.0,
    height: 1.3,
  );

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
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
    
    // Fallback locally stored user info
    final localUser = await AuthService.getUser();
    if (localUser != null) {
      _profileData['username'] = localUser['username'];
      _profileData['display_name'] = localUser['display_name'];
    }

    final data = await AuthService.fetchProfile();
    if (mounted) {
      if (data != null) {
        _profileData.addAll(data);
      }
      _populateControllers();
      setState(() => _isLoading = false);
    }
  }

  void _populateControllers() {
    // The user requested that the name must be obtained from username
    _nameCtrl.text = _profileData['username'] ?? _profileData['display_name'] ?? '';
    _ageCtrl.text = _profileData['age'] ?? '';
    _genderCtrl.text = _profileData['gender'] ?? '';
    _dobCtrl.text = _profileData['dob'] ?? '';
    _fatherNameCtrl.text = _profileData['father_name'] ?? '';
    _motherNameCtrl.text = _profileData['mother_name'] ?? '';
    _schoolCtrl.text = _profileData['school'] ?? '';
    _placeCtrl.text = _profileData['place'] ?? '';
    _hobbiesCtrl.text = _profileData['hobbies'] ?? '';
  }

  void _toggleEdit() {
    setState(() {
      _isEditing = !_isEditing;
      if (!_isEditing) {
        // Cancelled edit, restore controllers correctly
        _populateControllers();
      }
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    final updatedData = {
      "display_name": _nameCtrl.text.trim(),
      "age": _ageCtrl.text.trim(),
      "gender": _genderCtrl.text.trim(),
      "dob": _dobCtrl.text.trim(),
      "father_name": _fatherNameCtrl.text.trim(),
      "mother_name": _motherNameCtrl.text.trim(),
      "school": _schoolCtrl.text.trim(),
      "place": _placeCtrl.text.trim(),
      "hobbies": _hobbiesCtrl.text.trim(),
    };

    final success = await AuthService.updateProfile(updatedData);
    
    if (mounted) {
      if (success) {
        _profileData.addAll(updatedData);
        _isEditing = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile.'), backgroundColor: Colors.red),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate() async {
    if (!_isEditing) return;
    DateTime initialDate = DateTime.now();
    if (_dobCtrl.text.isNotEmpty) {
      try {
        initialDate = DateFormat('yyyy-MM-dd').parse(_dobCtrl.text);
      } catch (_) {}
    }
    
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000), // Adjust for target child age range
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.deepPurple,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        _dobCtrl.text = DateFormat('yyyy-MM-dd').format(pickedDate);
      });
    }
  }

  void _logout() async {
    await AuthService.logout();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: const Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          "Student Profile",
          style: _baseTextStyle.copyWith(
            color: const Color(0xFF2D3142),
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_rounded, color: Colors.deepPurple),
              onPressed: _toggleEdit,
              tooltip: 'Edit Profile',
            )
          else
            IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
              onPressed: _toggleEdit,
              tooltip: 'Cancel',
            ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: _logout,
            tooltip: 'Logout',
          )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAvatarSection(),
                const SizedBox(height: 32),
                _buildSectionTitle('Personal Details'),
                const SizedBox(height: 16),
                _buildFieldCard([
                  _buildTextField(
                    label: 'Full Name',
                    controller: _nameCtrl,
                    icon: Icons.person_rounded,
                    mandatory: true,
                  ),
                  const Divider(height: 1),
                  _buildTextField(
                    label: 'Date of Birth',
                    controller: _dobCtrl,
                    icon: Icons.calendar_month_rounded,
                    readOnly: true,
                    onTap: _selectDate,
                  ),
                  const Divider(height: 1),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Age',
                          controller: _ageCtrl,
                          icon: Icons.cake_rounded,
                          keyboardType: TextInputType.number,
                          hideBorder: true,
                        ),
                      ),
                      Container(height: 48, width: 1, color: Colors.grey.shade200),
                      Expanded(
                        child: _buildTextField(
                          label: 'Gender',
                          controller: _genderCtrl,
                          icon: Icons.wc_rounded,
                          hideBorder: true,
                        ),
                      ),
                    ],
                  ),
                ]),
                const SizedBox(height: 24),
                _buildSectionTitle('Family & Contact'),
                const SizedBox(height: 16),
                _buildFieldCard([
                  _buildTextField(
                    label: "Father's Name",
                    controller: _fatherNameCtrl,
                    icon: Icons.face_rounded,
                  ),
                  const Divider(height: 1),
                  _buildTextField(
                    label: "Mother's Name",
                    controller: _motherNameCtrl,
                    icon: Icons.face_3_rounded,
                  ),
                  const Divider(height: 1),
                  _buildTextField(
                    label: "Location / Place",
                    controller: _placeCtrl,
                    icon: Icons.home_rounded,
                  ),
                ]),
                const SizedBox(height: 24),
                _buildSectionTitle('Education & Interests'),
                const SizedBox(height: 16),
                _buildFieldCard([
                  _buildTextField(
                    label: 'School',
                    controller: _schoolCtrl,
                    icon: Icons.school_rounded,
                  ),
                  const Divider(height: 1),
                  _buildTextField(
                    label: 'Hobbies',
                    controller: _hobbiesCtrl,
                    icon: Icons.palette_rounded,
                    maxLines: 2,
                  ),
                ]),
                const SizedBox(height: 40),
                if (_isEditing)
                  ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 4,
                    ),
                    child: Text(
                      'Save Changes',
                      style: _baseTextStyle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.deepPurple.shade200, width: 3),
              boxShadow: [
                BoxShadow(color: Colors.deepPurple.withOpacity(0.1), blurRadius: 16, offset: const Offset(0, 8)),
              ],
            ),
            child: const CircleAvatar(
              radius: 50,
              backgroundColor: Color(0xFFE8EAF6),
              child: Icon(Icons.person_rounded, size: 60, color: Colors.deepPurple),
            ),
          ),
          if (!_isEditing) ...[
            const SizedBox(height: 16),
            Text(
              _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Unknown Student',
              style: _baseTextStyle.copyWith(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF2D3142)),
            ),
            const SizedBox(height: 4),
            Text(
              _profileData['username'] != null ? '@${_profileData['username']}' : 'Student Profile',
              style: _baseTextStyle.copyWith(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Text(
                'Active Medical Record',
                style: _baseTextStyle.copyWith(fontSize: 12, color: Colors.green.shade700, fontWeight: FontWeight.bold),
              ),
            )
          ]
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Text(
        title,
        style: _baseTextStyle.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Colors.deepPurple.shade700,
        ),
      ),
    );
  }

  Widget _buildFieldCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
        border: Border.all(color: Colors.grey.shade100, width: 1.5),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool mandatory = false,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool hideBorder = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: TextFormField(
        controller: controller,
        enabled: _isEditing,
        readOnly: readOnly,
        onTap: onTap,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: _baseTextStyle.copyWith(
          fontSize: _isEditing ? 16 : 17,
          color: _isEditing ? Colors.black87 : Colors.black54,
          fontWeight: _isEditing ? FontWeight.normal : FontWeight.w600,
        ),
        validator: mandatory
            ? (val) {
                if (val == null || val.trim().isEmpty) return 'Required';
                return null;
              }
            : null,
        decoration: InputDecoration(
          labelText: mandatory ? '$label *' : label,
          labelStyle: _baseTextStyle.copyWith(color: Colors.grey.shade500),
          icon: Icon(icon, color: _isEditing ? Colors.deepPurple.shade300 : Colors.grey.shade400, size: 24),
          border: hideBorder ? InputBorder.none : null,
          enabledBorder: hideBorder ? InputBorder.none : const UnderlineInputBorder(borderSide: BorderSide(color: Colors.transparent)),
          focusedBorder: hideBorder ? InputBorder.none : const UnderlineInputBorder(borderSide: BorderSide(color: Colors.transparent)),
          disabledBorder: hideBorder ? InputBorder.none : const UnderlineInputBorder(borderSide: BorderSide(color: Colors.transparent)),
          fillColor: Colors.transparent,
          filled: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }
}

