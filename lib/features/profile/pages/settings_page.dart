import 'package:flutter/material.dart';

import '../../../core/services/app_config.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _apiController = TextEditingController();
  final _wsController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _apiController.text = AppConfig.apiBaseUrl;
    _wsController.text = AppConfig.wsRobotUrl;
  }

  @override
  void dispose() {
    _apiController.dispose();
    _wsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await AppConfig.save(
        apiBaseUrl: _apiController.text.trim(),
        wsRobotUrl: _wsController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu cấu hình')),
      );
    } catch (error) {
      setState(() => _error = 'Save failed: $error');
    } finally {
      if (!mounted) return;
      setState(() => _isSaving = false);
    }
  }

  Future<void> _reset() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await AppConfig.reset();
      _apiController.text = AppConfig.apiBaseUrl;
      _wsController.text = AppConfig.wsRobotUrl;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã khôi phục mặc định')),
      );
    } catch (error) {
      setState(() => _error = 'Reset failed: $error');
    } finally {
      if (!mounted) return;
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Cấu hình kết nối'),
        backgroundColor: const Color(0xFF4894FE),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildField(
                controller: _apiController,
                label: 'API Base URL',
                hint: 'http://10.0.2.2:5999/api',
              ),
              _buildField(
                controller: _wsController,
                label: 'WS Robot URL',
                hint: 'ws://10.0.2.2:5999/ws/robot',
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : _reset,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4894FE),
                        side: const BorderSide(color: Color(0xFF4894FE)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Mặc định'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4894FE),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(_isSaving ? 'Đang lưu...' : 'Lưu'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Lưu ý: nếu đang có kết nối WebSocket, hãy mở lại màn hình để áp dụng URL mới.',
                style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Required';
          }
          return null;
        },
      ),
    );
  }
}
