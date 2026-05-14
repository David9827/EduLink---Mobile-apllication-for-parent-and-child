import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../models/books.dart';
import '../providers/books_provider.dart';
import 'story_detail_page.dart';
import 'add_story_page.dart';
import 'story_list_page.dart';
import '../../../shared/widgets/retry_error_state.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
class BooksTab extends StatefulWidget {
  const BooksTab({super.key});
  static const String routeName = '/books';

  @override
  State<BooksTab> createState() => _BooksTabState();
}

class _BooksTabState extends State<BooksTab> {
  int _selectedAgeFilter = 0;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BooksProvider>().loadStories();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final provider = context.watch<BooksProvider>();
    final stories = _applyAgeFilter(provider.stories);
    final todayLabel = DateFormat.yMMMMEEEEd().format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: RefreshIndicator(
        onRefresh: () {
          if (provider.query.isEmpty) {
            return provider.loadStories();
          }
          return provider.searchStories(provider.query);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  height: 260,
                  width: double.infinity,
                  padding: const EdgeInsets.only(top: 50, left: 20, right: 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF5B7FFF), Color(0xFF3354F4)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(40),
                      bottomRight: Radius.circular(40),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () => _openMenu(context),
                            borderRadius: BorderRadius.circular(8), // Bo góc cho vùng gợn sóng (tuỳ chọn)
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Mở rộng vùng bấm cho dễ chạm
                              child: Row(
                                mainAxisSize: MainAxisSize.min, // Giữ cụm này nhỏ gọn
                                children: const [
                                  Icon(Iconsax.menu_board5, color: Colors.white, size: 30),
                                  SizedBox(width: 8), // Khoảng cách giữa icon và chữ
                                  Text(
                                    'Provider place',
                                    style: TextStyle(color: Colors.white, fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.white.withOpacity(0.5),
                            backgroundImage: const NetworkImage('https://github.com/user-attachments/assets/4c1011f9-cf29-4bbd-acad-1404b8179685'),
                          ),
                        ],
                      ),
                      Text(
                        'Reading App',
                        style: GoogleFonts.playwriteIe(
                          textStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            //fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      Text(
                        'You have ${stories.length} stories!',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        todayLabel,
                        style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: -25,
                  child: Container(
                    width: size.width - 40,
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search, color: Colors.grey.shade400),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search books...',
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                              border: InputBorder.none,
                            ),
                            onChanged: _onSearchChanged,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 55),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFilterButton('All', _selectedAgeFilter == 0, () {
                  setState(() => _selectedAgeFilter = 0);
                }),
                _buildFilterButton('1-8 age', _selectedAgeFilter == 1, () {
                  setState(() => _selectedAgeFilter = 1);
                }),
                _buildFilterButton('9-16 age', _selectedAgeFilter == 2, () {
                  setState(() => _selectedAgeFilter = 2);
                }),
                _buildFilterButton('18+', _selectedAgeFilter == 3, () {
                  setState(() => _selectedAgeFilter = 3);
                }),
              ],
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildContent(provider, stories),
            ),
            const SizedBox(height: 30),
          ],
          ),
        ),
      ),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final query = value.trim();
      final provider = context.read<BooksProvider>();
      if (query.isEmpty) {
        provider.loadStories();
      } else {
        provider.searchStories(query);
      }
    });
  }

  Future<void> _openMenu(BuildContext context) async {
    final selection = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              _buildMenuItem(
                icon: Icons.add_circle_outline,
                label: 'Thêm truyện',
                value: 'add',
              ),
              _buildMenuItem(
                icon: Icons.edit_note_outlined,
                label: 'Bản nháp',
                value: 'drafts',
              ),
              _buildMenuItem(
                icon: Icons.archive_outlined,
                label: 'Lưu trữ',
                value: 'archived',
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || selection == null) return;

    if (selection == 'add') {
      final created = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const AddStoryPage(),
        ),
      );
      if (created == true && mounted) {
        context.read<BooksProvider>().loadStories();
      }
      return;
    }

    if (selection == 'drafts') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const StoryListPage(
            title: 'Bản nháp',
            status: 'DRAFT',
          ),
        ),
      );
      return;
    }

    if (selection == 'archived') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const StoryListPage(
            title: 'Lưu trữ',
            status: 'ARCHIVED',
          ),
        ),
      );
    }
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(value),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF3354F4)),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String text, bool isActive, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF5B7FFF) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF5B7FFF),
            width: 1.5,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isActive ? Colors.white : const Color(0xFF5B7FFF),
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  List<Story> _applyAgeFilter(List<Story> stories) {
    if (_selectedAgeFilter == 0) {
      return stories;
    }
    if (_selectedAgeFilter == 1) {
      return stories.where((story) => story.minAge <= 8 && story.maxAge >= 1).toList();
    }
    if (_selectedAgeFilter == 2) {
      return stories.where((story) => story.minAge >= 9 && story.maxAge <= 16).toList();
    }
    return stories.where((story) => story.minAge <= 99 && story.maxAge >= 14).toList();
  }

  Widget _buildContent(BooksProvider provider, List<Story> stories) {
    if (provider.isLoading && provider.stories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.error != null && provider.stories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: RetryErrorState(
          message: provider.error!,
          onRetry: () {
            if (provider.query.isEmpty) {
              provider.loadStories();
            } else {
              provider.searchStories(provider.query);
            }
          },
          title: 'Cannot load stories',
          retryLabel: 'Retry',
        ),
      );
    }

    if (stories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text('No stories found'),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 15,
        mainAxisSpacing: 20,
        mainAxisExtent: 210,
      ),
      itemCount: stories.length,
      itemBuilder: (context, index) {
        return _buildStoryCard(context, stories[index]);
      },
    );
  }

  Widget _buildStoryCard(BuildContext context, Story story) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => StoryDetailPage(story: story),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(2, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  story.imgUrl,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 34,
            child: Text(
              story.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '${story.minAge}-${story.maxAge} ages',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
