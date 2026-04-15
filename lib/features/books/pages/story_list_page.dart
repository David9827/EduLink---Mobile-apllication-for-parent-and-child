import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../../../shared/widgets/retry_error_state.dart';
import '../models/books.dart';
import '../services/books_service.dart';
import 'story_detail_page.dart';
import 'add_story_page.dart';

class StoryListPage extends StatefulWidget {
  const StoryListPage({
    super.key,
    required this.title,
    required this.status,
  });

  final String title;
  final String status;

  @override
  State<StoryListPage> createState() => _StoryListPageState();
}

class _StoryListPageState extends State<StoryListPage> {
  final _service = BooksService();
  bool _isLoading = true;
  String? _error;
  List<Story> _stories = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final stories = await _service.fetchStoriesByStatus(widget.status);
      if (!mounted) return;
      setState(() => _stories = stories);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.userFacingMessage);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Load failed. Please try again.');
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF3354F4),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          RetryErrorState(
            message: _error!,
            onRetry: _load,
            title: 'Cannot load stories',
            retryLabel: 'Retry',
          ),
        ],
      );
    }
    if (_stories.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 80),
          Center(child: Text('No stories found')),
        ],
      );
    }

    final isDraft = widget.status == 'DRAFT';
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 15,
        mainAxisSpacing: 20,
        mainAxisExtent: isDraft ? 250 : 210,
      ),
      itemCount: _stories.length,
      itemBuilder: (context, index) => _buildStoryCard(_stories[index]),
    );
  }

  Widget _buildStoryCard(Story story) {
    final isDraft = widget.status == 'DRAFT';
    return GestureDetector(
      onTap: () {
        if (isDraft) return;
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
          if (isDraft) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _openDraft(story.id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF3354F4),
                  side: const BorderSide(color: Color(0xFF3354F4)),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Viết tiếp',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openDraft(String storyId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final draft = await _service.fetchDraftById(storyId);
      if (!mounted) return;
      Navigator.of(context).pop();
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AddStoryPage(draft: draft),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.userFacingMessage)),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Load draft failed. Please try again.')),
      );
    }
  }
}
