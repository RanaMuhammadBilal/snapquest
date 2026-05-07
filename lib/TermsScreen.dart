import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  // Helper widget to keep the code clean for bullet points
  Widget _buildBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("• ", style: TextStyle(fontSize: 16, color: Colors.black87)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  // Helper widget for section headers
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const CupertinoNavigationBar(
        previousPageTitle: 'Back',
        middle: Text("Terms & Conditions"),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Container(
            decoration: BoxDecoration(
              color: CupertinoColors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- HEADER ---
                const Text(
                  "Terms & Conditions – SnapQuest",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black),
                ),
                const SizedBox(height: 8),
                Text(
                  "Last updated: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}",
                  style: const TextStyle(color: CupertinoColors.systemGrey, fontSize: 14),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Welcome to SnapQuest! By creating an account or using our app, you agree to the following Terms & Conditions. Please read them carefully.",
                  style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
                ),

                // --- 1. Acceptance of Terms ---
                _buildSectionHeader("1. Acceptance of Terms"),
                const Text("By registering on SnapQuest, you confirm that:", style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4)),
                const SizedBox(height: 8),
                _buildBullet("You are at least 13 years old."),
                _buildBullet("You agree to follow these Terms and our Privacy Policy."),
                const Text("If you do not agree, please do not use the app.", style: TextStyle(fontSize: 15, color: Colors.black87, fontStyle: FontStyle.italic)),

                // --- 2. Account Responsibility ---
                _buildSectionHeader("2. Account Responsibility"),
                _buildBullet("You are responsible for keeping your login details secure."),
                _buildBullet("You are responsible for all activities that happen under your account."),
                _buildBullet("SnapQuest is not liable for any loss caused by unauthorized access to your account."),

                // --- 3. User Conduct ---
                _buildSectionHeader("3. User Conduct"),
                const Text("You agree not to:", style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4)),
                const SizedBox(height: 8),
                _buildBullet("Post illegal, abusive, hateful, or harmful content."),
                _buildBullet("Harass, threaten, or impersonate others."),
                _buildBullet("Share false information or spam."),
                _buildBullet("Violate any local or international laws."),
                const SizedBox(height: 8),
                const Text(
                  "SnapQuest has the right to remove content or suspend accounts that break these rules.",
                  style: TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w600),
                ),

                // --- 4. Content Ownership ---
                _buildSectionHeader("4. Content Ownership"),
                _buildBullet("You keep ownership of the content you post."),
                _buildBullet("By posting on SnapQuest, you allow us to display and share your content within the app."),
                _buildBullet("You must only upload content that you have the right to use."),

                // --- 5. Privacy & Data ---
                _buildSectionHeader("5. Privacy & Data"),
                _buildBullet("We respect your privacy."),
                _buildBullet("Your personal data is handled according to our Privacy Policy."),
                _buildBullet("We do not sell your personal information to third parties."),

                // --- 6. App Usage ---
                _buildSectionHeader("6. App Usage"),
                const Text("You agree not to:", style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4)),
                const SizedBox(height: 8),
                _buildBullet("Try to hack, modify, or reverse-engineer the app."),
                _buildBullet("Use automated systems (bots) to access the app."),
                _buildBullet("Interfere with the app’s performance or security."),

                // --- 7. Termination of Account ---
                _buildSectionHeader("7. Termination of Account"),
                const Text("SnapQuest may:", style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4)),
                const SizedBox(height: 8),
                _buildBullet("Suspend or permanently delete your account if you violate these Terms."),
                _buildBullet("Remove content without notice if it breaks our rules."),
                const SizedBox(height: 8),
                const Text("You may delete your account anytime from the app settings.", style: TextStyle(fontSize: 15, color: Colors.black87)),

                // --- 8. Limitation of Liability ---
                _buildSectionHeader("8. Limitation of Liability"),
                const Text("SnapQuest is not responsible for:", style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4)),
                const SizedBox(height: 8),
                _buildBullet("User-generated content."),
                _buildBullet("Loss of data due to technical issues."),
                _buildBullet("Any damages caused by misuse of the app."),
                const SizedBox(height: 8),
                const Text("You use SnapQuest at your own risk.", style: TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w600)),

                // --- 9. Changes to Terms ---
                _buildSectionHeader("9. Changes to Terms"),
                const Text(
                  "We may update these Terms at any time.\n\nYou will be notified of major changes, and continued use means you accept the updated Terms.",
                  style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
                ),

                // --- 10. Contact Us ---
                _buildSectionHeader("10. Contact Us"),
                const Text(
                  "If you have questions about these Terms, contact us at:",
                  style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemGrey6,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("📧 ", style: TextStyle(fontSize: 18)),
                      Text(
                        "snapquestappofficial@gmail.com",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: CupertinoColors.activeBlue),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40), // Bottom padding
              ],
            ),
          ),
        ),
      ),
    );
  }
}