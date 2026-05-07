import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class UiHelper {


  Widget customTextField({VoidCallback? onSuffixIconTap ,required Icon icon ,required TextEditingController controller ,bool obscureCheck = false, bool obscurePassword = false,
  required String hint, double width = 300}) {
    return SizedBox(
      width: width,
      child: CupertinoTextField(
        controller: controller,

        placeholder: hint,
        clearButtonMode: obscureCheck ? OverlayVisibilityMode.never : OverlayVisibilityMode.editing,
        obscureText: obscureCheck ? obscurePassword : false,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        prefix:  Padding(
          padding: EdgeInsets.only(left: 8),
          child: icon,
        ),
        suffix: obscureCheck ?  GestureDetector(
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
          color: CupertinoColors.systemGrey6,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
  // 🛠️ DEDICATED USERNAME TEXT FIELD
  Widget customTextFieldUsername({
    required Icon icon,
    required TextEditingController controller,
    required String hint,
    double width = 300,
    Function(String)? onChanged, // Added to detect typing
    Widget? suffix,              // Added to show the checkmark/spinner
  }) {
    return SizedBox(
      width: width,
      child: CupertinoTextField(
        controller: controller,
        placeholder: hint,
        onChanged: onChanged, // Wires up the live check
        autocorrect: false,   // Crucial for usernames so the phone doesn't "fix" them
        textCapitalization: TextCapitalization.none, // Usernames are usually lowercase
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        prefix: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: icon,
        ),
        suffix: suffix != null
            ? Padding(
          padding: const EdgeInsets.only(right: 12),
          child: suffix,
        )
            : null,
        decoration: BoxDecoration(
          color: CupertinoColors.systemGrey6,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
  Widget customTextFieldOtp({
    VoidCallback? onSuffixIconTap,
    required Widget icon, // Changed to Widget to allow flexible icons
    required TextEditingController controller,
    bool obscureCheck = false,
    bool obscurePassword = false,
    required String hint,
    double width = 300,
    Widget? suffix, // Added this parameter
    int? maxLength, // Added for OTP
    TextInputType keyboardType = TextInputType.text,
    ValueChanged<String>? onChanged,
  }) {
    return SizedBox(
      width: width,
      child: CupertinoTextField(
        controller: controller,
        placeholder: hint,
        maxLength: maxLength,
        keyboardType: keyboardType,
        onChanged: onChanged,
        clearButtonMode: obscureCheck ? OverlayVisibilityMode.never : OverlayVisibilityMode.editing,
        obscureText: obscureCheck ? obscurePassword : false,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        prefix: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: icon,
        ),
        // Logic: Use provided suffix (OTP), otherwise use Password eye, otherwise null
        suffix: suffix ?? (obscureCheck
            ? GestureDetector(
          onTap: onSuffixIconTap,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(
              obscurePassword ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
              color: CupertinoColors.systemGrey,
            ),
          ),
        )
            : null),
        decoration: BoxDecoration(
          color: CupertinoColors.systemGrey6,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
  Widget buildPostCard(int index) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 0),
      color: CupertinoColors.systemBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header: User Info [cite: 33]
          const Padding(
            padding: EdgeInsets.all(12.0),
            child: Row(
              children: [
                CircleAvatar(radius: 18, backgroundColor: CupertinoColors.systemGrey4),
                SizedBox(width: 10),
                Text("username", style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          // Post Image [cite: 32]
          Container(
            height: 400,
            width: double.infinity,
            color: CupertinoColors.systemGrey6,
            child: const Icon(CupertinoIcons.photo, size: 100, color: Colors.grey),
          ),
          // Interaction Bar: Like & Comment [cite: 34]
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                const Icon(CupertinoIcons.heart, size: 28),
                const SizedBox(width: 15),
                const Icon(CupertinoIcons.chat_bubble, size: 26),
                const Spacer(),
                const Icon(CupertinoIcons.bookmark, size: 26),
              ],
            ),
          ),
          // Caption [cite: 31]
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.0),
            child: Text("One photo a day keeps the creativity flowing! #SnapQuest"),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  void showCustomSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Iconsax.info_circle, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF222222), // Sleek dark grey/black
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        // 🛠️ THE FIX: bottom: 90 pushes it above the bottom nav bar!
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
        const begin = Offset(1.0, 0.0); // 1.0 on X axis means starting off-screen to the right
        const end = Offset.zero;        // 0.0 means center of the screen
        const curve = Curves.easeInOutCubic; // Smooth iOS-like curve

        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        var offsetAnimation = animation.drive(tween);

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
      // Optional: Make the transition last a tiny bit longer for a premium feel
      transitionDuration: const Duration(milliseconds: 350),
    );
  }
}
