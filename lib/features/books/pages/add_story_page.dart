import 'package:flutter/material.dart';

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
    final draft = widget.draft;
    if (draft != null) {
      _titleController.text = draft.title;
      _contentController.text = draft.content;
      _topicIdController.text = draft.topicId ?? '';
      _minAgeController.text = draft.minAge.toString();
      _maxAgeController.text = draft.maxAge.toString();
      _imgUrlController.text = draft.imgUrl;
      _status = draft.status;
      if (_maxSegmentCharsController.text.trim().isEmpty) {
        _maxSegmentCharsController.text = '240';
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final text = _contentController.text;
        _contentController.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
      });
    } else {
      _maxSegmentCharsController.text = '240';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _topicIdController.dispose();
    _minAgeController.dispose();
    _maxAgeController.dispose();
    _imgUrlController.dispose();
    _maxSegmentCharsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final maxSegmentChars = _parseIntOrDefault(_maxSegmentCharsController.text.trim(), 240);
      if (widget.draft == null) {
        await _service.createStory(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          topicId: _topicIdController.text.trim(),
          minAge: int.parse(_minAgeController.text.trim()),
          maxAge: int.parse(_maxAgeController.text.trim()),
          imgUrl: _imgUrlController.text.trim(),
          status: _status,
          maxSegmentChars: maxSegmentChars,
        );
      } else {
        await _service.updateDraft(
          storyId: widget.draft!.id,
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          topicId: _topicIdController.text.trim(),
          minAge: int.parse(_minAgeController.text.trim()),
          maxAge: int.parse(_maxAgeController.text.trim()),
          imgUrl: _imgUrlController.text.trim(),
          status: _status,
          maxSegmentChars: maxSegmentChars,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      setState(() => _error = error.userFacingMessage);
    } catch (error) {
      setState(() => _error = 'Create story failed. Please try again.');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.draft != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(isEditing ? 'Chế độ tác giả' : 'Chế độ tác giả'),
        backgroundColor: const Color(0xFF3354F4),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildHeader(isEditing),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Thông tin truyện',
                children: [
                  _buildTextField(
                    controller: _titleController,
                    label: 'Tiêu đề',
                    icon: Icons.title,
                  ),
                  _buildTextField(
                    controller: _contentController,
                    label: 'Nội dung',
                    icon: Icons.article_outlined,
                    maxLines: 10,
                  ),
                  _buildTextField(
                    controller: _topicIdController,
                    label: 'Topic ID',
                    icon: Icons.category_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Độ tuổi & hiển thị',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _minAgeController,
                          label: 'Min Age',
                          icon: Icons.child_care_outlined,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          controller: _maxAgeController,
                          label: 'Max Age',
                          icon: Icons.elderly_outlined,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  _buildTextField(
                    controller: _imgUrlController,
                    label: 'Image URL',
                    icon: Icons.image_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Cài đặt phát',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _status,
                          isExpanded: true,
                          decoration: _inputDecoration(
                            label: 'Status',
                            icon: Icons.verified_outlined,
                          ),
                          items: const [
                            DropdownMenuItem(value: 'DRAFT', child: Text('DRAFT')),
                            DropdownMenuItem(value: 'PUBLISHED', child: Text('PUBLISHED')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _status = value);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          controller: _maxSegmentCharsController,
                          label: 'Max Segment Chars',
                          icon: Icons.segment_outlined,
                          keyboardType: TextInputType.number,
                          requiredField: false,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3354F4),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(_isSubmitting ? 'Đang lưu...' : (isEditing ? 'Lưu' : 'Thêm')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isEditing) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF3354F4).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.menu_book_outlined, color: Color(0xFF3354F4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? 'Viết tiếp bản nháp' : 'Tạo truyện mới',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  isEditing
                      ? 'Chỉnh sửa nội dung và lưu lại bản nháp.'
                      : 'Điền đầy đủ thông tin để tạo truyện mới.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B2B5A),
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: _inputDecoration(label: label, icon: icon),
        validator: requiredField
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, required IconData icon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF6B7280)),
      filled: true,
      fillColor: const Color(0xFFF7F8FB),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF3354F4), width: 1.2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  int _parseIntOrDefault(String raw, int fallback) {
    final parsed = int.tryParse(raw);
    return parsed ?? fallback;
  }
}
