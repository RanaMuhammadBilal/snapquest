import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'Provider/PostProvider.dart';
import 'Provider/ThemeProvider.dart'; //  Added ThemeProvider
import 'Screens/SubTabs/CommentsSheet.dart';
import 'Screens/SubTabs/UserProfileScreen.dart';

class UiHelper {
  //  HELPER: Get dynamic colors based on theme type
  Color _getIconColor(BuildContext context, ThemeProvider provider) {
    return provider.currentThemeType == ThemeModeType.custom
        ? provider.customIconColor
        : CupertinoColors.label.resolveFrom(context);
  }

  Widget customTextField({VoidCallback? onSuffixIconTap, required Icon icon, required TextEditingController controller, bool obscureCheck = false, bool obscurePassword = false, required String hint, double width = 300}) {
    return Builder(builder: (context) {
      final theme = CupertinoTheme.of(context);
      final provider = Provider.of<ThemeProvider>(context);
      final textColor = CupertinoColors.label.resolveFrom(context);

      return SizedBox(
        width: width,
        child: CupertinoTextField(
          controller: controller,
          placeholder: hint,
          style: TextStyle(color: textColor), //  Themed Text
          placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
          clearButtonMode: obscureCheck ? OverlayVisibilityMode.never : OverlayVisibilityMode.editing,
          obscureText: obscureCheck ? obscurePassword : false,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          prefix: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Icon(icon.icon, color: _getIconColor(context, provider)), //  Themed Icon
          ),
          suffix: obscureCheck ? GestureDetector(
            onTap: onSuffixIconTap,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(
                obscurePassword ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                color: CupertinoColors.systemGrey,
              ),
            ),
          ) : null,
          decoration: BoxDecoration(
            color: CupertinoColors.systemFill.resolveFrom(context), //  Adaptive background
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    });
  }

  Widget customTextFieldUsername({required Icon icon, required TextEditingController controller, required String hint, double width = 300, Function(String)? onChanged, Widget? suffix}) {
    return Builder(builder: (context) {
      final provider = Provider.of<ThemeProvider>(context);
      final textColor = CupertinoColors.label.resolveFrom(context);

      return SizedBox(
        width: width,
        child: CupertinoTextField(
          controller: controller,
          placeholder: hint,
          style: TextStyle(color: textColor),
          placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
          onChanged: onChanged,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          prefix: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Icon(icon.icon, color: _getIconColor(context, provider)),
          ),
          suffix: suffix != null ? Padding(padding: const EdgeInsets.only(right: 12), child: suffix) : null,
          decoration: BoxDecoration(
            color: CupertinoColors.systemFill.resolveFrom(context),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    });
  }

  Widget customTextFieldOtp({VoidCallback? onSuffixIconTap, required Widget icon, required TextEditingController controller, bool obscureCheck = false, bool obscurePassword = false, required String hint, double width = 300, Widget? suffix, int? maxLength, TextInputType keyboardType = TextInputType.text, ValueChanged<String>? onChanged}) {
    return Builder(builder: (context) {
      final textColor = CupertinoColors.label.resolveFrom(context);

      return SizedBox(
        width: width,
        child: CupertinoTextField(
          controller: controller,
          placeholder: hint,
          maxLength: maxLength,
          style: TextStyle(color: textColor),
          placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
          keyboardType: keyboardType,
          onChanged: onChanged,
          clearButtonMode: obscureCheck ? OverlayVisibilityMode.never : OverlayVisibilityMode.editing,
          obscureText: obscureCheck ? obscurePassword : false,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          prefix: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: icon,
          ),
          suffix: suffix ?? (obscureCheck ? GestureDetector(
            onTap: onSuffixIconTap,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(
                obscurePassword ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                color: CupertinoColors.systemGrey,
              ),
            ),
          ) : null),
          decoration: BoxDecoration(
            color: CupertinoColors.systemFill.resolveFrom(context),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    });
  }

  void showCustomSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    //  Resolve a high-contrast background for the snackbar
    final bool isDark = CupertinoTheme.of(context).brightness == Brightness.dark;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Iconsax.info_circle, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: isDark ? const Color(0xFF333333) : const Color(0xFF222222),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.only(bottom: 90, left: 20, right: 20),
        duration: const Duration(seconds: 2),
        elevation: 6,
      ),
    );
  }

  Route slideInFromRight(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOutCubic;
        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(position: animation.drive(tween), child: child);
      },
      transitionDuration: const Duration(milliseconds: 350),
    );
  }
}

class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  const PostCard({super.key, required this.post});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _isExpanded = false;
  late bool _isLiked;
  late int _likeCount;
  late int _commentCount;
  late bool _isFollowing;
  late bool _isMe;
  bool _isFollowLoading = false;

  @override
  void initState() {
    super.initState();
    _syncStateWithWidget();
  }

  @override
  void didUpdateWidget(PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.post != oldWidget.post) {
      _syncStateWithWidget();
    }
  }

  void _syncStateWithWidget() {
    _isLiked = widget.post['has_liked'] ?? false;
    _likeCount = int.tryParse(widget.post['like_count']?.toString() ?? '0') ?? 0;
    _commentCount = int.tryParse(widget.post['comment_count']?.toString() ?? '0') ?? 0;
    _isFollowing = widget.post['is_following'] ?? false;
    _isMe = widget.post['is_me'] ?? false;
  }

  void _toggleLike() {
    final postId = widget.post['id'];
    final postOwnerId = widget.post['user_id'];
    if (postId == null) return;
    final bool wasLiked = _isLiked;
    setState(() {
      _isLiked = !_isLiked;
      _isLiked ? _likeCount++ : _likeCount--;
    });
    Provider.of<PostProvider>(context, listen: false).toggleLike(postId, postOwnerId, wasLiked);
  }

  Future<void> _toggleFollow() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final targetUserId = widget.post['user_id'];
    if (currentUserId == null || targetUserId == null) return;
    setState(() => _isFollowLoading = true);
    try {
      if (_isFollowing) {
        await Supabase.instance.client.from('follows').delete().eq('follower_id', currentUserId).eq('following_id', targetUserId);
        if (mounted) setState(() => _isFollowing = false);
      } else {
        await Supabase.instance.client.from('follows').insert({'follower_id': currentUserId, 'following_id': targetUserId});
        if (mounted) setState(() => _isFollowing = true);
      }
    } catch (e) {
      debugPrint("Follow error: $e");
    } finally {
      if (mounted) setState(() => _isFollowLoading = false);
    }
  }

  String _formatTimeAgo(String? timestamp) {
    if (timestamp == null) return '';
    final date = DateTime.parse(timestamp).toLocal();
    Duration difference = DateTime.now().difference(date);
    if (difference.isNegative) difference = difference.abs();
    if (difference.inSeconds < 60) return difference.inSeconds < 5 ? 'Just now' : '${difference.inSeconds} seconds ago';
    if (difference.inMinutes < 60) return '${difference.inMinutes} minutes ago';
    if (difference.inHours < 24) return '${difference.inHours} hours ago';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    return '${(difference.inDays / 7).floor()} weeks ago';
  }

  @override
  Widget build(BuildContext context) {
    final theme = CupertinoTheme.of(context);
    final provider = Provider.of<ThemeProvider>(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    final profile = widget.post['profiles'] ?? {};
    final String username = profile['username'] ?? "user";
    final String? avatarUrl = profile['avatar_url'];
    final String imageUrl = widget.post['image_url'] ?? '';

    // 🛠️ CAPTION FIX STARTS HERE
    // .trim() removes excessive spaces at the very beginning and end
    final String fullCaption = (widget.post['caption'] ?? "").toString().trim();
    final int commentCount = int.tryParse(widget.post['comment_count']?.toString() ?? '0') ?? 0;
    final String timeAgo = _formatTimeAgo(widget.post['created_at']);

    const int charLimit = 70;

    // Check if it's over 70 chars OR if it contains more than 1 line break
    final int newlineCount = '\n'.allMatches(fullCaption).length;
    final bool isLong = fullCaption.length > charLimit || newlineCount > 1;

    String displayCaption = fullCaption;

    if (!_isExpanded && isLong) {
      // 1. Cut the text at 70 characters if needed
      String truncated = fullCaption.length > charLimit
          ? fullCaption.substring(0, charLimit)
          : fullCaption;

      // 2. Flatten any newlines into a single space so it fits beautifully in maxLines: 2
      // This ensures the "... more" button is never pushed out of the screen.
      truncated = truncated.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

      displayCaption = "$truncated...";
    }
    // 🛠️ CAPTION FIX ENDS HERE

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      color: theme.scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- POST HEADER ---
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.push(context, CupertinoPageRoute(builder: (context) => UserProfileScreen(user: profile)));
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                        backgroundImage: avatarUrl != null ? CachedNetworkImageProvider(avatarUrl) : null,
                        child: avatarUrl == null ? Icon(CupertinoIcons.person, color: subTextColor) : null,
                      ),
                      const SizedBox(width: 10),
                      Text(username, style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                    ],
                  ),
                ),
                if (!_isMe && !_isFollowing) ...[
                  Text(" • ", style: TextStyle(color: subTextColor, fontWeight: FontWeight.bold)),
                  GestureDetector(
                    onTap: _isFollowLoading ? null : _toggleFollow,
                    behavior: HitTestBehavior.opaque,
                    child: _isFollowLoading
                        ? const CupertinoActivityIndicator(radius: 7)
                        : Text(
                      "Follow",
                      style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // --- IMAGE SECTION ---
          if (imageUrl.isNotEmpty)
            AspectRatio(
              aspectRatio: 4 / 5,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: CupertinoColors.systemFill.resolveFrom(context), child: const Center(child: CupertinoActivityIndicator())),
                errorWidget: (context, url, error) => Container(
                  color: CupertinoColors.systemFill.resolveFrom(context),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.exclamationmark_triangle, size: 40, color: subTextColor),
                      const SizedBox(height: 8),
                      Text("Image not available", style: TextStyle(color: subTextColor)),
                    ],
                  ),
                ),
              ),
            )
          else
            Container(
              height: 400,
              width: double.infinity,
              color: CupertinoColors.systemFill.resolveFrom(context),
              child: Icon(CupertinoIcons.photo, size: 50, color: subTextColor),
            ),

          // --- INTERACTION BAR ---
          Padding(
            padding: const EdgeInsets.only(left: 12.0, right: 12.0, top: 12.0, bottom: 6.0),
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleLike,
                  child: Icon(
                    _isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                    size: 28,
                    color: _isLiked ? CupertinoColors.destructiveRed : (provider.currentThemeType == ThemeModeType.custom ? provider.customIconColor : textColor),
                  ),
                ),
                const SizedBox(width: 15),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => Padding(
                        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                        child: CommentsSheet(postId: widget.post['id'], postOwnerId: widget.post['user_id']),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.chat_bubble, size: 26, color: (provider.currentThemeType == ThemeModeType.custom ? provider.customIconColor : textColor)),
                      if (commentCount > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Text(
                            "$commentCount ${commentCount == 1 ? 'comment' : 'comments'}",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor),
                          ),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),

          // --- LIKES COUNTER ---
          if (_likeCount > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Text("$_likeCount ${_likeCount == 1 ? 'like' : 'likes'}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
            ),

          const SizedBox(height: 4),

          // --- CAPTION SECTION ---
          if (fullCaption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () { if (isLong) setState(() => _isExpanded = !_isExpanded); },
                child: RichText(
                  // When expanded, we allow infinite lines to show all the spacing
                  maxLines: _isExpanded ? null : 2,
                  text: TextSpan(
                    style: TextStyle(color: textColor, fontSize: 14, height: 1.3),
                    children: [
                      TextSpan(text: "$username ", style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: displayCaption),
                      if (isLong && !_isExpanded)
                        TextSpan(
                          text: " more",
                          style: const TextStyle(color: CupertinoColors.systemGrey, fontWeight: FontWeight.w600),
                          recognizer: TapGestureRecognizer()..onTap = () => setState(() => _isExpanded = true),
                        ),
                      if (isLong && _isExpanded)
                        TextSpan(
                          text: " ...less",
                          style: const TextStyle(color: CupertinoColors.systemGrey, fontWeight: FontWeight.w600),
                          recognizer: TapGestureRecognizer()..onTap = () => setState(() => _isExpanded = false),
                        ),
                    ],
                  ),
                ),
              ),
            ),

          // --- COMMENTS SECTION ---
          Padding(
            padding: const EdgeInsets.only(left: 12.0, top: 6.0),
            child: GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                    child: CommentsSheet(postId: widget.post['id'], postOwnerId: widget.post['user_id']),
                  ),
                );
              },
              child: Text(
                commentCount > 0 ? "View all $commentCount comments" : "Add a comment...",
                style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 14),
              ),
            ),
          ),

          // --- TIMESTAMP ---
          Padding(
            padding: const EdgeInsets.only(left: 12.0, top: 4.0),
            child: Text(timeAgo, style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 12, fontWeight: FontWeight.w400)),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}