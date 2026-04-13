import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/api_client.dart';
import '../../../shared/widgets/retry_error_state.dart';
import '../models/profile.dart';
import '../providers/profile_provider.dart';
import '../services/profile_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  static const String routeName = '/profile/edit';

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  static const Color _primaryBlue = Color(0xFF4894FE);
  static const Color _bg = Color(0xFFF6F8FB);
  static const Color _textGrey = Color(0xFF7D7D7D);

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _roleController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _seeded = false;
  bool _isSaving = false;
  bool _isChangingPassword = false;
  bool _isActive = true;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  String? _passwordError;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _seed(Profile? profile) {
    if (_seeded || profile == null) return;
    _seeded = true;
    _fullNameController.text = profile.fullName;
    _emailController.text = profile.email;
    _roleController.text = profile.role;
    _phoneController.text = profile.phone;
    _bioController.text = profile.bio;
    _isActive = profile.active;
  }

  Future<void> _showAvatarSheet() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Update avatar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildSheetItem(
                icon: Icons.photo_library_outlined,
                title: 'Choose from gallery',
                onTap: () => _showSnack('Gallery picker not connected yet.'),
              ),
              _buildSheetItem(
                icon: Icons.photo_camera_outlined,
                title: 'Take a photo',
                onTap: () => _showSnack('Camera not connected yet.'),
              ),
              _buildSheetItem(
                icon: Icons.delete_outline,
                title: 'Remove current avatar',
                isDestructive: true,
                onTap: () => _showSnack('Remove avatar not connected yet.'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated (UI only).')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfilesProvider>();
    final profile = provider.profile;
    _seed(profile);

    if (provider.isLoading && profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (provider.error != null && profile == null) {
      return Scaffold(
        body: RetryErrorState(
          message: provider.error!,
          onRetry: provider.fetchProfile,
          title: 'Cannot load profile',
          retryLabel: 'Retry',
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Edit profile', style: TextStyle(color: Colors.black)),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildHeader(profile?.avatarUrl),
              const SizedBox(height: 20),
              _buildSection(
                title: 'Personal details',
                subtitle: 'Make sure this information is accurate.',
                child: Column(
                  children: [
                    _buildField(
                      controller: _fullNameController,
                      label: 'Full name',
                      hint: 'Your full name',
                      icon: Icons.person_outline,
                      validator: _requiredValidator,
                    ),
                    _buildField(
                      controller: _emailController,
                      label: 'Email',
                      hint: 'you@email.com',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: _requiredValidator,
                    ),
                    _buildField(
                      controller: _phoneController,
                      label: 'Phone',
                      hint: '+84 123 456 789',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Role & bio',
                subtitle: 'Let others know who you are.',
                child: Column(
                  children: [
                    _buildField(
                      controller: _roleController,
                      label: 'Role',
                      hint: 'Student / Teacher',
                      icon: Icons.badge_outlined,
                      validator: _requiredValidator,
                    ),
                    _buildField(
                      controller: _bioController,
                      label: 'Bio',
                      hint: 'A short introduction',
                      icon: Icons.notes_outlined,
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Status',
                subtitle: 'Control whether your profile is visible.',
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isActive ? 'Active profile' : 'Hidden profile',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Switch(
                      value: _isActive,
                      activeColor: _primaryBlue,
                      onChanged: (value) => setState(() => _isActive = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Change password',
                subtitle: 'Use a strong password with at least 8 characters.',
                child: Column(
                  children: [
                    _buildField(
                      controller: _currentPasswordController,
                      label: 'Current password',
                      hint: 'Enter current password',
                      icon: Icons.lock_outline,
                      obscureText: !_showCurrentPassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _showCurrentPassword = !_showCurrentPassword,
                        ),
                        icon: Icon(
                          _showCurrentPassword ? Icons.visibility_off : Icons.visibility,
                          color: _textGrey,
                        ),
                      ),
                      validator: _currentPasswordValidator,
                    ),
                    _buildField(
                      controller: _newPasswordController,
                      label: 'New password',
                      hint: 'Create new password',
                      icon: Icons.lock_reset,
                      obscureText: !_showNewPassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _showNewPassword = !_showNewPassword),
                        icon: Icon(
                          _showNewPassword ? Icons.visibility_off : Icons.visibility,
                          color: _textGrey,
                        ),
                      ),
                      validator: _newPasswordValidator,
                    ),
                    _buildField(
                      controller: _confirmPasswordController,
                      label: 'Confirm password',
                      hint: 'Re-enter new password',
                      icon: Icons.lock_outline,
                      obscureText: !_showConfirmPassword,
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _showConfirmPassword = !_showConfirmPassword,
                        ),
                        icon: Icon(
                          _showConfirmPassword ? Icons.visibility_off : Icons.visibility,
                          color: _textGrey,
                        ),
                      ),
                      validator: _confirmPasswordValidator,
                    ),
                    if (_passwordError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _passwordError!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _changePassword,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _primaryBlue,
                          side: const BorderSide(color: _primaryBlue),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Update password'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(_isSaving ? 'Saving...' : 'Save changes'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tip: tap the avatar to update your photo.',
                style: TextStyle(color: _textGrey, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String? avatarUrl) {
    final resolvedUrl = (avatarUrl ?? '').isNotEmpty
        ? avatarUrl!
        : 'https://i.pravatar.cc/300?img=44';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE7F0FF), Color(0xFFF8FAFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _showAvatarSheet,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 58,
                    backgroundImage: NetworkImage(resolvedUrl),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _primaryBlue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit, size: 16, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Tap to update avatar',
            style: TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: _textGrey)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: _primaryBlue),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: const Color(0xFFF9FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        obscureText: obscureText,
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  bool get _passwordFieldsEmpty {
    return _currentPasswordController.text.trim().isEmpty &&
        _newPasswordController.text.trim().isEmpty &&
        _confirmPasswordController.text.trim().isEmpty;
  }

  String? _currentPasswordValidator(String? value) {
    if (!_isChangingPassword && _passwordFieldsEmpty) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _newPasswordValidator(String? value) {
    if (!_isChangingPassword && _passwordFieldsEmpty) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    if (value.trim().length < 8) {
      return 'At least 8 characters';
    }
    return null;
  }

  String? _confirmPasswordValidator(String? value) {
    if (!_isChangingPassword && _passwordFieldsEmpty) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    if (value.trim() != _newPasswordController.text.trim()) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _changePassword() async {
    setState(() {
      _isChangingPassword = true;
      _passwordError = null;
    });
    if (!_formKey.currentState!.validate()) {
      setState(() => _isChangingPassword = false);
      return;
    }
    setState(() => _isSaving = true);
    try {
      final service = ProfileService();
      await service.changePassword(
        currentPassword: _currentPasswordController.text.trim(),
        newPassword: _newPasswordController.text.trim(),
        confirmPassword: _confirmPasswordController.text.trim(),
      );
    } on ApiException catch (error) {
      setState(() => _passwordError = error.userFacingMessage);
    } catch (error) {
      setState(() => _passwordError = 'Update password failed: $error');
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isChangingPassword = false;
    });
    if (_passwordError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_passwordError!)),
      );
      return;
    }
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password updated successfully.')),
    );
  }

  Widget _buildSheetItem({
    required IconData icon,
    required String title,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDestructive ? const Color(0xFFFFECEC) : const Color(0xFFEAF2FF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: isDestructive ? Colors.redAccent : _primaryBlue),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isDestructive ? Colors.redAccent : Colors.black,
        ),
      ),
      onTap: onTap,
    );
  }
}
