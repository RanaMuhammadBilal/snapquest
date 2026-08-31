import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  //  Helper widget to keep the code clean for bullet points
  Widget _buildBullet(String text, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("• ", style: TextStyle(fontSize: 16, color: textColor.withValues(alpha:0.8))),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 15, color: textColor.withValues(alpha:0.9), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  //  Helper widget for section headers
  Widget _buildSectionHeader(String title, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0),
      child: Text(
        title,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    //  Theme Extraction
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = theme.brightness == Brightness.dark;

    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    // Resolve Card Color: custom if available, otherwise fallback to system background
    final cardColor = themeProvider.currentThemeType == ThemeModeType.custom
        ? themeProvider.customCardColor
        : (isDark ? const Color(0xFF1C1C1E) : CupertinoColors.white);

    return CupertinoPageScaffold(
      backgroundColor: theme.scaffoldBackgroundColor, //  Themed BG
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: 'Back',
        middle: Text("Terms & Conditions", style: TextStyle(color: textColor)),
        backgroundColor: theme.scaffoldBackgroundColor,
        border: null, // Keeps the matte look clean
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Container(
            decoration: BoxDecoration(
              color: cardColor, //  Dynamic Card Surface
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  //  Subtle shadow that fades in dark mode
                  color: isDark ? Colors.black.withValues(alpha:0.2) : Colors.black.withValues(alpha:0.05),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: const EdgeInsets.all(22.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER 
                Text(
                  "Terms & Conditions – SnapQuest",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor),
                ),
                const SizedBox(height: 8),
                Text(
                  "Last updated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}",
                  style: TextStyle(color: subTextColor, fontSize: 13),
                ),
                const SizedBox(height: 20),
                Text(
                  "Welcome to SnapQuest! By creating an account or using our app, you agree to the following Terms & Conditions. Please read them carefully.",
                  style: TextStyle(fontSize: 15, color: textColor.withValues(alpha:0.9), height: 1.4),
                ),

                // --- 1. Acceptance of Terms ---
                _buildSectionHeader("1. Acceptance of Terms", textColor),
                Text("By registering on SnapQuest, you confirm that:", style: TextStyle(fontSize: 15, color: textColor.withValues(alpha:0.9))),
                const SizedBox(height: 12),
                _buildBullet("You are at least 13 years old.", textColor),
                _buildBullet("You agree to follow these Terms and our Privacy Policy.", textColor),
                const SizedBox(height: 4),
                Text("If you do not agree, please do not use the app.", style: TextStyle(fontSize: 14, color: subTextColor, fontStyle: FontStyle.italic)),

                // --- 2. Account Responsibility ---
                _buildSectionHeader("2. Account Responsibility", textColor),
                _buildBullet("You are responsible for keeping your login details secure.", textColor),
                _buildBullet("You are responsible for all activities that happen under your account.", textColor),
                _buildBullet("SnapQuest is not liable for any loss caused by unauthorized access.", textColor),

                // --- 3. User Conduct ---
                _buildSectionHeader("3. User Conduct", textColor),
                Text("You agree not to:", style: TextStyle(fontSize: 15, color: textColor.withValues(alpha:0.9))),
                const SizedBox(height: 12),
                _buildBullet("Post illegal, abusive, or harmful content.", textColor),
                _buildBullet("Harass, threaten, or impersonate others.", textColor),
                _buildBullet("Share false information or spam.", textColor),
                const SizedBox(height: 12),
                Text(
                  "SnapQuest reserves the right to remove content or suspend accounts that break these rules.",
                  style: TextStyle(fontSize: 15, color: textColor, fontWeight: FontWeight.w600),
                ),

                // --- 4. Content Ownership ---
                _buildSectionHeader("4. Content Ownership", textColor),
                _buildBullet("You keep ownership of the content you post.", textColor),
                _buildBullet("We have permission to display your content in-app.", textColor),

                // --- 5. Termination ---
                _buildSectionHeader("5. Termination", textColor),
                Text(
                  "We may suspend or delete accounts that violate these Terms. You may delete your account anytime from settings.",
                  style: TextStyle(fontSize: 15, color: textColor.withValues(alpha:0.9), height: 1.4),
                ),

                // --- 6. Contact Us ---
                _buildSectionHeader("6. Contact Us", textColor),
                Text(
                  "If you have questions about these Terms, reach out:",
                  style: TextStyle(fontSize: 15, color: textColor.withValues(alpha:0.9)),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemFill.resolveFrom(context), //  Adaptive Fill
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("📧 ", style: TextStyle(fontSize: 18)),
                      Flexible(
                        child: Text(
                          "snapquestappofficial@gmail.com",
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: theme.primaryColor //  Brand Primary
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}