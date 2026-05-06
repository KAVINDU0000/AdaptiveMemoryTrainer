import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'main_platform_home.dart';

const _cream = Color(0xFFFFF8E8);
const _ink = Color(0xFF263238);
const _blue = Color(0xFF3B82F6);
const _green = Color(0xFF22C55E);
const _purple = Color(0xFF7C3AED);
const _softRed = Color(0xFFFFE4E6);

const List<_AvatarChoice> _avatars = [
  _AvatarChoice('fox', 'Fox', '🦊', Color(0xFFFFE8CC)),
  _AvatarChoice('panda', 'Panda', '🐼', Color(0xFFE8E2FF)),
  _AvatarChoice('lion', 'Lion', '🦁', Color(0xFFFFF1C7)),
  _AvatarChoice('koala', 'Koala', '🐨', Color(0xFFDDEBFF)),
  _AvatarChoice('frog', 'Frog', '🐸', Color(0xFFDDF7E5)),
  _AvatarChoice('cat', 'Cat', '🐱', Color(0xFFFFE1E8)),
];

const List<_PictureIcon> _pictureIcons = [
  _PictureIcon('apple', 'Apple', '🍎', Color(0xFFFFE1E8)),
  _PictureIcon('dog', 'Dog', '🐶', Color(0xFFFFF1C7)),
  _PictureIcon('rocket', 'Rocket', '🚀', Color(0xFFDDEBFF)),
  _PictureIcon('pizza', 'Pizza', '🍕', Color(0xFFFFE8CC)),
  _PictureIcon('robot', 'Robot', '🤖', Color(0xFFE8E2FF)),
  _PictureIcon('sun', 'Sun', '☀️', Color(0xFFFFF7B8)),
  _PictureIcon('star', 'Star', '⭐', Color(0xFFFFEDB5)),
  _PictureIcon('tree', 'Tree', '🌳', Color(0xFFDDF7E5)),
  _PictureIcon('car', 'Car', '🚗', Color(0xFFD8F3FF)),
];

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final List<_PictureIcon> _passwordIcons = [];
  _AvatarChoice _avatar = _avatars.first;
  bool _loading = false;
  bool _googleLoading = false;
  String? _errorMsg;

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _nameCtrl.dispose();
    _userCtrl.dispose();
    super.dispose();
  }

  String get _picturePassword =>
      'Pic1${_passwordIcons.map((icon) => icon.id).join()}!';

  int get _stepsDone {
    var count = 0;
    if (_nameCtrl.text.trim().isNotEmpty) count++;
    if (_userCtrl.text.trim().isNotEmpty) count++;
    if (_passwordIcons.length == 3) count++;
    return count;
  }

  void _goHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainPlatformHome()),
      (route) => false,
    );
  }

  void _say(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, style: const TextStyle(fontSize: 16)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _blue,
        ),
      );
  }

  void _toggleIcon(_PictureIcon icon) {
    setState(() {
      _errorMsg = null;
      if (_passwordIcons.contains(icon)) {
        _passwordIcons.remove(icon);
      } else if (_passwordIcons.length < 3) {
        _passwordIcons.add(icon);
      }
    });
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordIcons.length != 3) {
      setState(() => _errorMsg = 'Oops! Pick 3 pictures for your password.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    final displayName = '${_avatar.emoji} ${_nameCtrl.text.trim()}';
    final user = await AuthService.signup(
      _userCtrl.text.trim(),
      _picturePassword,
      displayName,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (user != null) {
      _goHome();
    } else {
      setState(() => _errorMsg = 'Oops! That username may already be taken.');
    }
  }

  Future<void> _signupWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _errorMsg = null;
    });
    final user = await AuthService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (user != null) {
      _goHome();
    } else {
      setState(() => _errorMsg = 'Oops! Google sign-in did not work.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(),
                const SizedBox(height: 16),
                _buildHeader(),
                const SizedBox(height: 18),
                _ProgressCaterpillar(done: _stepsDone, total: 3),
                const SizedBox(height: 18),
                _buildCard(),
                const SizedBox(height: 18),
                _buildLoginRow(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Align(
      alignment: Alignment.centerLeft,
      child: IconButton.filled(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back_rounded),
        style: IconButton.styleFrom(
          backgroundColor: _blue,
          foregroundColor: Colors.white,
          fixedSize: const Size(48, 48),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            color: const Color(0xFFDDF7E5),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _green, width: 3),
          ),
          child: const Center(child: Text('🌟', style: TextStyle(fontSize: 34))),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Text(
            'Make your profile',
            style: TextStyle(
              color: _ink,
              fontSize: 29,
              fontWeight: FontWeight.w900,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD7DCE8), width: 2),
      ),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMsg != null) ...[
              _OopsBanner(message: _errorMsg!),
              const SizedBox(height: 16),
            ],
            _AudioLabel(
              icon: Icons.face_rounded,
              label: 'Pick your avatar',
              onListen: () => _say('Pick the character you like best.'),
            ),
            const SizedBox(height: 10),
            _AvatarGrid(
              selected: _avatar,
              onChanged: (avatar) => setState(() => _avatar = avatar),
            ),
            const SizedBox(height: 20),
            _AudioLabel(
              icon: Icons.badge_rounded,
              label: 'Your name',
              onListen: () => _say('Type your name here.'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.5),
              validator: (v) => AuthService.validateDisplayName(v ?? ''),
              decoration: _inputDecoration('Type your name'),
            ),
            const SizedBox(height: 18),
            _AudioLabel(
              icon: Icons.person_rounded,
              label: 'Login name',
              onListen: () => _say('Choose a short username for logging in.'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _userCtrl,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.5),
              validator: (v) => AuthService.validateUsername(v ?? ''),
              decoration: _inputDecoration('Example: nimal123'),
            ),
            const SizedBox(height: 20),
            _AudioLabel(
              icon: Icons.grid_view_rounded,
              label: 'Picture password',
              onListen: () => _say('Pick three secret pictures. Remember the order.'),
            ),
            const SizedBox(height: 10),
            _SelectedPasswordRow(selected: _passwordIcons),
            const SizedBox(height: 12),
            _PicturePasswordGrid(
              selected: _passwordIcons,
              onTap: _toggleIcon,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 60,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _signup,
                icon: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Icon(Icons.check_circle_rounded, size: 28),
                label: Text(
                  _loading ? 'Making...' : 'Create',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 56,
              child: OutlinedButton.icon(
                onPressed: _googleLoading ? null : _signupWithGoogle,
                icon: _googleLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: _purple, strokeWidth: 2.5),
                      )
                    : const Icon(Icons.qr_code_2_rounded, color: _purple, size: 25),
                label: const Text('Parent / Google Setup'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink,
                  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  side: const BorderSide(color: _purple, width: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginRow() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Already made one?',
          style: TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w700),
        ),
        TextButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.login_rounded, color: _purple),
          label: const Text(
            'Login',
            style: TextStyle(color: _purple, fontWeight: FontWeight.w900, fontSize: 17),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 17),
      filled: true,
      fillColor: const Color(0xFFFFFCF2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFB8C2D6), width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFB8C2D6), width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _blue, width: 4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFE11D48), width: 3),
      ),
    );
  }
}

class _AvatarChoice {
  const _AvatarChoice(this.id, this.name, this.emoji, this.color);
  final String id;
  final String name;
  final String emoji;
  final Color color;
}

class _PictureIcon {
  const _PictureIcon(this.id, this.name, this.emoji, this.color);
  final String id;
  final String name;
  final String emoji;
  final Color color;
}

class _AudioLabel extends StatelessWidget {
  const _AudioLabel({required this.icon, required this.label, required this.onListen});
  final IconData icon;
  final String label;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: _blue, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.5,
            ),
          ),
        ),
        IconButton.filled(
          onPressed: onListen,
          icon: const Icon(Icons.volume_up_rounded),
          style: IconButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white),
          tooltip: 'Listen',
        ),
      ],
    );
  }
}

class _ProgressCaterpillar extends StatelessWidget {
  const _ProgressCaterpillar({required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(total, (index) {
        final active = index < done;
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 20,
            decoration: BoxDecoration(
              color: active ? _green : const Color(0xFFD7DCE8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: index == 0
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Text('🙂', style: TextStyle(fontSize: 14)),
                    ),
                  )
                : null,
          ),
        );
      }),
    );
  }
}

class _AvatarGrid extends StatelessWidget {
  const _AvatarGrid({required this.selected, required this.onChanged});
  final _AvatarChoice selected;
  final ValueChanged<_AvatarChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _avatars.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.18,
      ),
      itemBuilder: (context, index) {
        final avatar = _avatars[index];
        final isSelected = avatar.id == selected.id;
        return InkWell(
          onTap: () => onChanged(avatar),
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: avatar.color,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isSelected ? _green : Colors.white, width: isSelected ? 4 : 2),
            ),
            child: Center(child: Text(avatar.emoji, style: const TextStyle(fontSize: 32))),
          ),
        );
      },
    );
  }
}

class _SelectedPasswordRow extends StatelessWidget {
  const _SelectedPasswordRow({required this.selected});
  final List<_PictureIcon> selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (index) {
        final hasIcon = index < selected.length;
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 58,
            decoration: BoxDecoration(
              color: hasIcon ? selected[index].color : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: hasIcon ? _green : const Color(0xFFB8C2D6), width: 3),
            ),
            child: Center(
              child: Text(
                hasIcon ? selected[index].emoji : '${index + 1}',
                style: TextStyle(
                  fontSize: hasIcon ? 28 : 20,
                  fontWeight: FontWeight.w900,
                  color: hasIcon ? _ink : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _PicturePasswordGrid extends StatelessWidget {
  const _PicturePasswordGrid({required this.selected, required this.onTap});
  final List<_PictureIcon> selected;
  final ValueChanged<_PictureIcon> onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pictureIcons.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final item = _pictureIcons[index];
        final selectedIndex = selected.indexOf(item);
        final isSelected = selectedIndex >= 0;
        return InkWell(
          onTap: () => onTap(item),
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: item.color,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isSelected ? _green : Colors.white, width: isSelected ? 4 : 2),
            ),
            child: Stack(
              children: [
                Center(child: Text(item.emoji, style: const TextStyle(fontSize: 32))),
                if (isSelected)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: CircleAvatar(
                      radius: 13,
                      backgroundColor: _green,
                      child: Text(
                        '${selectedIndex + 1}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OopsBanner extends StatelessWidget {
  const _OopsBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _softRed,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFB7185), width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.sentiment_dissatisfied_rounded, color: Color(0xFFE11D48), size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
