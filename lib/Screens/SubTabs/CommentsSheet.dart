import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../Provider/PostProvider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider

class CommentsSheet extends StatefulWidget {
  final String postId;
  final String postOwnerId;

  const CommentsSheet({super.key, required this.postId, required this.postOwnerId});

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final TextEditingController _commentController = TextEditingController();
  List<dynamic> _comments = [];
  bool _isLoading = true;
  bool _isPosting = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    final provider = Provider.of<PostProvider>(context, listen: false);
    final comments = await provider.fetchComments(widget.postId);
    if (mounted) {
      setState(() {
        _comments = comments;
        _isLoading = false;
      });
    }
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isPosting = true);

    final provider = Provider.of<PostProvider>(context, listen: false);
    final newComment = await provider.postComment(widget.postId, widget.postOwnerId, text);

    if (mounted) {
      setState(() => _isPosting = false);
      if (newComment != null) {
        setState(() {
          _comments.add(newComment);
          _commentController.clear();
        });
        FocusManager.instance.primaryFocus?.unfocus();
      }
    }
  }

  String _formatTimeAgo(String? timestamp) {
    if (timestamp == null) return '';
    final date = DateTime.tryParse(timestamp)?.toLocal();
    if (date == null) return '';
    Duration difference = DateTime.now().difference(date);
    if (difference.isNegative) difference = difference.abs();

    if (difference.inSeconds < 60) return '${difference.inSeconds}s';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    return '${difference.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    //  Theme Extraction
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final dividerColor = themeProvider.currentThemeType == ThemeModeType.custom
        ? themeProvider.customDividerColor
        : CupertinoColors.separator.resolveFrom(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor, //  Themed BG
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          //  UI IMPROVEMENT: Standard iOS Draggable Handle
          const SizedBox(height: 10),
          Container(
            width: 40, height: 5,
            decoration: BoxDecoration(
              color: CupertinoColors.systemGrey4.resolveFrom(context),
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: dividerColor, width: 0.5))
            ),
            child: Center(
                child: Text(
                    "Comments",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)
                )
            ),
          ),

          // Comments List
          Expanded(
            child: _isLoading
                ? const Center(child: CupertinoActivityIndicator())
                : _comments.isEmpty
                ? Center(
                child: Text(
                    "No comments yet. Be the first!",
                    style: TextStyle(color: subTextColor)
                )
            )
                : ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _comments.length,
              itemBuilder: (context, index) {
                final comment = _comments[index];
                final profile = comment['profiles'] ?? {};
                final avatarUrl = profile['avatar_url'];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                        backgroundImage: avatarUrl != null ? CachedNetworkImageProvider(avatarUrl) : null,
                        child: avatarUrl == null ? Icon(CupertinoIcons.person, size: 18, color: subTextColor) : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                    profile['username'] ?? 'user',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: textColor)
                                ),
                                const SizedBox(width: 8),
                                Text(
                                    _formatTimeAgo(comment['created_at']),
                                    style: TextStyle(color: subTextColor, fontSize: 12)
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                                comment['content'] ?? '',
                                style: TextStyle(fontSize: 14, color: textColor, height: 1.3)
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Input Field Area
          SafeArea(
            child: Container(
              padding: const EdgeInsets.only(left: 16, right: 8, top: 8, bottom: 8),
              decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: dividerColor, width: 0.5))
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoTextField(
                      controller: _commentController,
                      placeholder: "Add a comment...",
                      style: TextStyle(color: textColor), //  Themed Input Text
                      placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                          color: CupertinoColors.systemFill.resolveFrom(context), //  Adaptive Fill
                          borderRadius: BorderRadius.circular(20)
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: _isPosting ? null : _submitComment,
                    child: _isPosting
                        ? const CupertinoActivityIndicator(radius: 10)
                        : Text(
                        "Post",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.primaryColor //  Themed Primary
                        )
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}