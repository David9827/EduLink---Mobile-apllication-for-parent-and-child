import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chats_provider.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});
  static const String routeName = '/chats';
  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  // Mã màu chuẩn từ thiết kế
  final Color primaryBlue = const Color(0xFF3369FF);
  final Color botBubbleColor = const Color(0xFFEFEFEF);
  final Color textDark = const Color(0xFF333333);
  final Color textGrey = const Color(0xFF8E8E8E);

  // Dữ liệu tin nhắn giả lập (Giống hệt trong ảnh của bạn)
  

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChatsProvider>().loadMessages(
            robotId: '4f864132-2c3f-4fff-9811-19a840e93473',
            page: 0,
            size: 20,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // 1. DANH SÁCH TIN NHẮN
          Expanded(
            child: Builder(
              builder: (context) {
                final provider = context.watch<ChatsProvider>();
                if (provider.isLoading && provider.messages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null && provider.messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(provider.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            context.read<ChatsProvider>().loadMessages(
                                  robotId: '4f864132-2c3f-4fff-9811-19a840e93473',
                                  page: 0,
                                  size: 20,
                                );
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final messages = provider.messages;
                return ListView.builder(
                  padding: const EdgeInsets.only(top: 20, bottom: 20),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _buildMessageBubble(
                      text: message.content,
                      isMe: message.isUser,
                    );
                  },
                );
              },
            ),
          ),

          // 2. THANH NHẬP VĂN BẢN (Nổi lơ lửng)
          _buildBottomInput(),
        ],
      ),
    );
  }

  // --- WIDGET APPBAR TÙY CHỈNH ---
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0, // Chống đổi màu nền khi cuộn trên Flutter 3+
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () {},
      ),
      title: Row(
        children: [
          // Avatar Bot trên AppBar
          const CircleAvatar(
            backgroundColor: Colors.transparent,
            radius: 18,
            backgroundImage: NetworkImage('https://cdn-icons-png.flaticon.com/512/4712/4712139.png'), // Icon bot mẫu
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ChatGPT',
                style: TextStyle(color: primaryBlue, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  const Text('Online', style: TextStyle(color: Color(0xFF22C55E), fontSize: 12)),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(icon: const Icon(Icons.volume_up_outlined, color: Colors.black54), onPressed: () {}),
        IconButton(icon: const Icon(Icons.ios_share, color: Colors.black54, size: 20), onPressed: () {}),
        const SizedBox(width: 5),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
      ),
    );
  }

  // --- WIDGET BONG BÓNG CHAT ---
  Widget _buildMessageBubble({required String text, required bool isMe}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end, // Căn đáy để avatar bot ngang với đuôi bong bóng
        children: [
          // Nếu là bot thì hiện Avatar nhỏ bên cạnh
          if (!isMe) ...[
            const CircleAvatar(
              radius: 12,
              backgroundColor: Colors.transparent,
              backgroundImage: NetworkImage('https://cdn-icons-png.flaticon.com/512/4712/4712139.png'),
            ),
            const SizedBox(width: 8),
          ],

          // Khối bong bóng chat
          Flexible( // Giúp chữ tự động xuống dòng khi quá dài
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: isMe ? primaryBlue : botBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  // Điểm mấu chốt: isMe thì vuông góc dưới-phải, bot thì vuông góc dưới-trái
                  bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(0),
                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(20),
                ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: isMe ? Colors.white : textDark,
                  fontSize: 15,
                  height: 1.4, // Tạo khoảng cách giữa các dòng chữ cho dễ nhìn
                ),
              ),
            ),
          ),

          // Giữ khoảng trống bên phải cho tin nhắn của bot để không chạm viền màn hình
          if (!isMe) const SizedBox(width: 40),
          if (isMe) const SizedBox(width: 20), // Khoảng trống nhỏ bên trái cho tin nhắn user
        ],
      ),
    );
  }

  // --- WIDGET THANH NHẬP VĂN BẢN (Nổi lơ lửng) ---
  Widget _buildBottomInput() {
    return Container(
      // Đẩy thanh chat lên một chút và tạo viền lề
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30), // Bo tròn thành hình viên thuốc
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 5), // Đổ bóng mờ xuống dưới
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Write your message',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                border: InputBorder.none, // Xóa gạch chân mặc định của TextField
              ),
            ),
          ),
          Icon(Icons.mic_none, color: Colors.grey.shade400, size: 26),
          const SizedBox(width: 10),
          Icon(Icons.send, color: primaryBlue, size: 26),
        ],
      ),
    );
  }
}
