import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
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
  // Bảng màu hiện đại đồng bộ với Profile Tab
  static const Color _primaryBlue = Color(0xFF3354F4);
  static const Color _bg = Color(0xFFF4F7FE);
  static const Color _textDark = Color(0xFF1E293B);
  static const Color _textGrey = Color(0xFF64748B);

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

  // =========================================================================
  // LOGIC GIỮ NGUYÊN
  // =========================================================================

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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 24),
              Text('Cập nhật ảnh đại diện', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _buildSheetItem(icon: Iconsax.gallery, title: 'Chọn từ thư viện', onTap: () => _showSnack('Gallery picker not connected yet.')),
              _buildSheetItem(icon: Iconsax.camera, title: 'Chụp ảnh mới', onTap: () => _showSnack('Camera not connected yet.')),
              _buildSheetItem(icon: Iconsax.trash, title: 'Xóa ảnh hiện tại', isDestructive: true, onTap: () => _showSnack('Remove avatar not connected yet.')),
            ],
          ),
        );
      },
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: _textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final provider = context.read<ProfilesProvider>();
    final success = await provider.updateProfile(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      role: _roleController.text.trim(),
      bio: _bioController.text.trim(),
      active: _isActive,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(provider.error ?? 'Failed to update profile.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  Future<void> _changePassword() async {
    setState(() { _isChangingPassword = true; _passwordError = null; });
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
    setState(() { _isSaving = false; _isChangingPassword = false; });
    if (_passwordError != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_passwordError!), backgroundColor: Colors.redAccent));
      return;
    }
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated successfully.'), backgroundColor: Colors.green));
  }

  // =========================================================================
  // UI LỘT XÁC
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfilesProvider>();
    final profile = provider.profile;
    _seed(profile);

    if (provider.isLoading && profile == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (provider.error != null && profile == null) {
      return Scaffold(
        body: RetryErrorState(message: provider.error!, onRetry: provider.fetchProfile, title: 'Cannot load profile', retryLabel: 'Retry'),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        title: Text('Chỉnh sửa hồ sơ', style: GoogleFonts.plusJakartaSans(color: _textDark, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(icon: const Icon(Iconsax.arrow_left_2, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Avatar Section
              _buildAvatarHeader(profile?.avatarUrl),

              const SizedBox(height: 32),

              // 1. Personal Details Card
              _buildSectionCard(
                title: 'Thông tin cá nhân',
                child: Column(
                  children: [
                    _buildField(controller: _fullNameController, label: 'Họ và tên', icon: Iconsax.user, validator: _requiredValidator),
                    _buildField(controller: _emailController, label: 'Email', icon: Iconsax.sms, keyboardType: TextInputType.emailAddress, validator: _requiredValidator),
                    _buildField(controller: _phoneController, label: 'Số điện thoại', icon: Iconsax.call, keyboardType: TextInputType.phone),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 2. Role & Bio & Status Card
              _buildSectionCard(
                title: 'Vai trò & Tiểu sử',
                child: Column(
                  children: [
                    _buildField(controller: _roleController, label: 'Vai trò (Role)', icon: Iconsax.tag, validator: _requiredValidator),
                    _buildField(controller: _bioController, label: 'Tiểu sử', icon: Iconsax.document_text, maxLines: 3),
                    const SizedBox(height: 12),
                    // Công tắc trạng thái
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: _isActive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1), shape: BoxShape.circle),
                            child: Icon(Iconsax.profile_circle, size: 18, color: _isActive ? Colors.green : Colors.red),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Trạng thái hồ sơ', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: _textDark, fontSize: 14)),
                                Text(_isActive ? 'Đang hoạt động (Công khai)' : 'Đang ẩn', style: TextStyle(color: _textGrey, fontSize: 12)),
                              ],
                            ),
                          ),
                          CupertinoSwitch(value: _isActive, activeColor: _primaryBlue, onChanged: (v) => setState(() => _isActive = v)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 3. Password Card
              _buildSectionCard(
                title: 'Đổi mật khẩu',
                child: Column(
                  children: [
                    _buildField(
                      controller: _currentPasswordController, label: 'Mật khẩu hiện tại', icon: Iconsax.lock, obscureText: !_showCurrentPassword,
                      suffixIcon: IconButton(onPressed: () => setState(() => _showCurrentPassword = !_showCurrentPassword), icon: Icon(_showCurrentPassword ? Iconsax.eye_slash : Iconsax.eye, color: _textGrey)),
                      validator: _currentPasswordValidator,
                    ),
                    _buildField(
                      controller: _newPasswordController, label: 'Mật khẩu mới', icon: Iconsax.password_check, obscureText: !_showNewPassword,
                      suffixIcon: IconButton(onPressed: () => setState(() => _showNewPassword = !_showNewPassword), icon: Icon(_showNewPassword ? Iconsax.eye_slash : Iconsax.eye, color: _textGrey)),
                      validator: _newPasswordValidator,
                    ),
                    _buildField(
                      controller: _confirmPasswordController, label: 'Xác nhận mật khẩu mới', icon: Iconsax.lock, obscureText: !_showConfirmPassword,
                      suffixIcon: IconButton(onPressed: () => setState(() => _showConfirmPassword = !_showConfirmPassword), icon: Icon(_showConfirmPassword ? Iconsax.eye_slash : Iconsax.eye, color: _textGrey)),
                      validator: _confirmPasswordValidator,
                    ),
                    if (_passwordError != null)
                      Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_passwordError!, style: const TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold))),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _changePassword,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _primaryBlue, side: const BorderSide(color: _primaryBlue, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('Cập nhật mật khẩu', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Main Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    shadowColor: _primaryBlue.withOpacity(0.4),
                  ),
                  child: _isSaving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('Lưu thay đổi', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildAvatarHeader(String? avatarUrl) {
    final resolvedUrl = (avatarUrl ?? '').isNotEmpty ? avatarUrl! : 'https://i.pravatar.cc/300?img=44';
    return Center(
      child: GestureDetector(
        onTap: _showAvatarSheet,
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _primaryBlue.withOpacity(0.3), width: 2)),
              child: CircleAvatar(radius: 54, backgroundColor: Colors.grey.shade200, backgroundImage: NetworkImage(resolvedUrl)),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: _primaryBlue, shape: BoxShape.circle, border: Border.all(color: _bg, width: 3)),
              child: const Icon(Iconsax.camera, size: 16, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller, required String label, required IconData icon,
    TextInputType keyboardType = TextInputType.text, int maxLines = 1, bool obscureText = false,
    Widget? suffixIcon, String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        obscureText: obscureText,
        style: GoogleFonts.inter(color: _textDark, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: _textGrey, fontSize: 14),
          prefixIcon: Icon(icon, color: _textGrey, size: 20),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _primaryBlue, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSheetItem({required IconData icon, required String title, bool isDestructive = false, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: isDestructive ? Colors.red.shade50 : const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: isDestructive ? Colors.redAccent : _primaryBlue, size: 20),
      ),
      title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: isDestructive ? Colors.redAccent : _textDark)),
      onTap: onTap,
    );
  }

  // --- VALIDATORS GIỮ NGUYÊN ---
  String? _requiredValidator(String? value) => (value == null || value.trim().isEmpty) ? 'Bắt buộc' : null;
  bool get _passwordFieldsEmpty => _currentPasswordController.text.trim().isEmpty && _newPasswordController.text.trim().isEmpty && _confirmPasswordController.text.trim().isEmpty;
  String? _currentPasswordValidator(String? value) => (!_isChangingPassword && _passwordFieldsEmpty) ? null : ((value == null || value.trim().isEmpty) ? 'Bắt buộc' : null);
  String? _newPasswordValidator(String? value) {
    if (!_isChangingPassword && _passwordFieldsEmpty) return null;
    if (value == null || value.trim().isEmpty) return 'Bắt buộc';
    if (value.trim().length < 8) return 'Ít nhất 8 ký tự';
    return null;
  }
  String? _confirmPasswordValidator(String? value) {
    if (!_isChangingPassword && _passwordFieldsEmpty) return null;
    if (value == null || value.trim().isEmpty) return 'Bắt buộc';
    if (value.trim() != _newPasswordController.text.trim()) return 'Mật khẩu không khớp';
    return null;
  }
}
