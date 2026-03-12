import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Skeleton loader that mimics conversation tile structure during chat list loading.
class ConversationListSkeleton extends StatelessWidget {
  const ConversationListSkeleton({
    super.key,
    this.tileCount = 6,
  });

  final int tileCount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final highlightColor = isDark ? Colors.grey.shade600 : Colors.grey.shade100;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      period: const Duration(milliseconds: 1200),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          tileCount.clamp(5, 7),
          (index) => _ConversationSkeletonTile(
            dense: ss.settings.denseChatTiles.value,
          ),
        ),
      ),
    );
  }
}

class _ConversationSkeletonTile extends StatelessWidget {
  const _ConversationSkeletonTile({this.dense = false});

  final bool dense;

  @override
  Widget build(BuildContext context) {
    final padding = dense ? 7.5 : 10.0;
    final placeholderColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.grey.shade700
        : Colors.grey.shade400;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: padding),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: placeholderColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 16,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: placeholderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 14,
                  width: MediaQuery.of(context).size.width * 0.5,
                  decoration: BoxDecoration(
                    color: placeholderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
