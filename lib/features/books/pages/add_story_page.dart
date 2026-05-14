import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Thêm google_fonts vào pubspec.yaml
import 'package:iconsax/iconsax.dart'; // Thêm iconsax vào pubspec.yaml

import '../../../core/services/api_client.dart';
import '../models/books.dart';
import '../services/books_service.dart';

class AddStoryPage extends StatefulWidget {
  const AddStoryPage({super.key, this.draft});
  final DraftStory? draft;

  @override
  State<AddStoryPage> createState() => _AddStoryPageState();
}

class _AddStoryPageState extends State<AddStoryPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = BooksService();

  // Controllers (Giữ nguyên logic của bạn)
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _topicIdController = TextEditingController();
  final _minAgeController = TextEditingController();
  final _maxAgeController = TextEditingController();
  final _imgUrlController = TextEditingController();
  final _maxSegmentCharsController = TextEditingController();

  String _status = 'DRAFT';
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Logic init giữ nguyên...
    if (widget.draft != null) {
      final d = widget.draft!;
      _titleController.text = d.title;
      _contentController.text = d.content;
      _topicIdController.text = d.topicId ?? '';
      _minAgeController.text = d.minAge.toString();
      _maxAgeController.text = d.maxAge.toString();
      _imgUrlController.text = d.imgUrl;
      _status = d.status;
    }
    _maxSegmentCharsController.text = widget.draft?.maxSegmentChars?.toString() ?? '240';
  }

  @override
  void dispose() {
    for (var c in [_titleController, _contentController, _topicIdController, _minAgeController, _maxAgeController, _imgUrlController, _maxSegmentCharsController]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.draft != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: const Color(0xFF3354F4),
        title: Text(
          isEditing ? 'Biên tập truyện' : 'Sáng tác mới',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: Colors.white),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Iconsax.arrow_left_2, color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          // Background Decor
          Container(
            height: 120,
            decoration: const BoxDecoration(
              color: Color(0xFF3354F4),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
          ),

          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildMainEditorSection(),
                  const SizedBox(height: 20),
                  _buildConfigSection(),
                  const SizedBox(height: 30),
                  _buildSubmitButton(isEditing),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // KHU VỰC VIẾT TRUYỆN CHÍNH
  Widget _buildMainEditorSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _titleController,
            style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF1B2B5A)),
            decoration: const InputDecoration(
              hintText: 'Nhập tiêu đề truyện...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: Color(0xFFBDC5D1)),
            ),
            validator: (v) => v!.isEmpty ? 'Vui lòng nhập tiêu đề' : null,
          ),
          const Divider(height: 30, thickness: 1, color: Color(0xFFF1F4F9)),
          TextFormField(
            controller: _contentController,
            maxLines: null,
            minLines: 8,
            style: GoogleFonts.inter(fontSize: 16, height: 1.6, color: const Color(0xFF3F4E77)),
            decoration: const InputDecoration(
              hintText: 'Bắt đầu viết nội dung tại đây...',
              border: InputBorder.none,
              hintStyle: TextStyle(color: Color(0xFFBDC5D1)),
            ),
            validator: (v) => v!.isEmpty ? 'Nội dung không được để trống' : null,
          ),
        ],
      ),
    );
  }

  // KHU VỰC CÀI ĐẶT THÔNG SỐ
  Widget _buildConfigSection() {
    return Column(
      children: [
        _buildInfoCard(
          title: 'Phân loại & Hình ảnh',
          child: Column(
            children: [
              _buildModernField(controller: _topicIdController, label: 'Chọn Topic', icon: Iconsax.category, isRequired: false),
              _buildModernField(controller: _imgUrlController, label: 'Đường dẫn ảnh bìa (URL)', icon: Iconsax.image, isRequired: false),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildInfoCard(
          title: 'Cấu hình hiển thị',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildModernField(controller: _minAgeController, label: 'Tuổi tối thiểu', icon: Iconsax.user_tick, isNumber: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildModernField(controller: _maxAgeController, label: 'Tuổi tối đa', icon: Iconsax.user_octagon, isNumber: true)),
                ],
              ),
              Row(
                children: [
                  Expanded(
                   child: DropdownButtonFormField<String>(
                     value: _status,
                      isExpanded: true,
                     decoration: _modernInputDeco('Trạng thái', Iconsax.status),
                     items: const [
                       DropdownMenuItem(value: 'DRAFT', child: Text('Bản nháp')),
                       DropdownMenuItem(value: 'PUBLISHED', child: Text('Công khai')),
                      ],
                      onChanged: (v) => setState(() => _status = v!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _buildModernField(controller: _maxSegmentCharsController, label: 'Max Chars', icon: Iconsax.text_block, isNumber: true)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF3354F4))),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildModernField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
    bool isRequired = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: _modernInputDeco(label, icon),
        validator: (v) {
          if (!isRequired) return null;
          return v!.isEmpty ? 'Bắt buộc' : null;
        },
      ),
    );
  }

  InputDecoration _modernInputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF8B96B1), fontSize: 13),
      prefixIcon: Icon(icon, size: 20, color: const Color(0xFF3354F4)),
      filled: true,
      fillColor: const Color(0xFFF8FAFF),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF3354F4), width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _buildSubmitButton(bool isEditing) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFF3354F4), Color(0xFF1A36B1)]),
        boxShadow: [
          BoxShadow(color: const Color(0xFF3354F4).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(isEditing ? 'Cập nhật truyện' : 'Phát hành truyện', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  // Logic _submit giữ nguyên như cũ của bạn...
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isSubmitting = true; _error = null; });
    try {
      final maxSegmentChars = int.tryParse(_maxSegmentCharsController.text) ?? 240;
      final topicId = _topicIdController.text.trim().isEmpty ? null : _topicIdController.text.trim();
      final imgUrl = _imgUrlController.text.trim().isEmpty ? null : _imgUrlController.text.trim();
      if (widget.draft == null) {
        await _service.createStory(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          topicId: topicId,
          minAge: int.parse(_minAgeController.text.trim()),
          maxAge: int.parse(_maxAgeController.text.trim()),
          imgUrl: imgUrl,
          status: _status,
          maxSegmentChars: maxSegmentChars,
        );
      } else {
        await _service.updateDraft(
          storyId: widget.draft!.id,
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          topicId: topicId,
          minAge: int.parse(_minAgeController.text.trim()),
          maxAge: int.parse(_maxAgeController.text.trim()),
          imgUrl: imgUrl,
          status: _status,
          maxSegmentChars: maxSegmentChars,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.userFacingMessage);
    } catch (e) {
      setState(() => _error = 'Có lỗi xảy ra, vui lòng thử lại.');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }
}
