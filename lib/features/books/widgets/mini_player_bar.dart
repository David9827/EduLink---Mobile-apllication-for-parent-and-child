import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/story_player_provider.dart';
import '../../home/providers/robots_provider.dart';

class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<StoryPlayerProvider>();
    final robotId = context.watch<RobotsProvider>().selectedRobotId;
    final story = player.story;
    if (story == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 86,
      child: Dismissible(
        key: ValueKey('mini-player-${story.id}'),
        direction: DismissDirection.horizontal,
        background: _buildDismissBackground(Alignment.centerLeft),
        secondaryBackground: _buildDismissBackground(Alignment.centerRight),
        onDismissed: (_) {
          player.clear();
          if (robotId != null) {
            player.stop(robotId: robotId);
          }
        },
        child: Material(
          elevation: 3,
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    story.imgUrl,
                    width: 48,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        story.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        player.isPlaying ? 'Đang phát' : 'Tạm dừng',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (player.error != null)
                        Text(
                          player.error!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.redAccent,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(player.isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  onPressed: player.isBusy || robotId == null
                      ? null
                      : () {
                          if (player.isPlaying) {
                            player.stop(robotId: robotId);
                          } else {
                            player.playStory(story, robotId: robotId);
                          }
                        },
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: player.isBusy || robotId == null ? null : () => player.next(robotId: robotId),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDismissBackground(Alignment alignment) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.close, color: Colors.redAccent),
    );
  }
}
