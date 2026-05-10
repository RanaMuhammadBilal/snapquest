import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 🛠️ Added Supabase
import '../../Provider/ThemeProvider.dart';

class ForgetPassword extends StatefulWidget {
  const ForgetPassword({super.key});
  @override
  State<StatefulWidget> createState() => ForgetPasswordState();
}

class ForgetPasswordState extends State<ForgetPassword> {
  final TextEditingController emailController = TextEditingController();
  bool _isLoading = false; // 🛠️ Track loading state

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  // 🛠️ The Core Supabase Function
  Future<void> _handleResetPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showDialog("Invalid Email", "Please enter a valid email address to proceed.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 🚀 SUPABASE CALL
      await Supabase.instance.client.auth.resetPasswordForEmail(
        email,
        // 🛠️ IMPORTANT: Configure this deep link in your Supabase Dashboard!
        redirectTo: 'io.supabase.snapquest://login-callback/',
      );

      if (mounted) {
        _showDialog(
          "Email Sent",
          "A password reset link has been sent to $email. Please check your inbox and spam folder.",
          onSuccess: () => Navigator.pop(context), // Go back to login
        );
      }
    } on AuthException catch (e) {
      _showDialog("Error", e.message);
    } catch (e) {
      _showDialog("Oops", "An unexpected error occurred. Please try again later.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🎨 Themed Feedback Dialog
  void _showDialog(String title, String message, {VoidCallback? onSuccess}) {
    final textColor = CupertinoColors.label.resolveFrom(context);
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title, style: TextStyle(color: textColor)),
        content: Text(message, style: TextStyle(color: textColor)),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text("OK"),
            onPressed: () {
              Navigator.pop(context);
              if (onSuccess != null) onSuccess();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🎨 Theme Resolution
    final theme = CupertinoTheme.of(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final isDark = theme.brightness == Brightness.dark;
    final height = MediaQuery.of(context).size.height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: CupertinoPageScaffold(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Color(0xffe0c3fc),
                      Color(0xff8ec5fc),
                    ])),
                child: Column(
                  children: [
                    SizedBox(
                      height: height * .25,
                      width: double.infinity,
                      child: const Center(
                        child: Text(
                          'Snap Quest',
                          style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
                        child: Container(
                          color: theme.scaffoldBackgroundColor,
                          width: double.infinity,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                const SizedBox(height: 30),
                                Text(
                                  'Forget Password?',
                                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Enter your email to reset password',
                                  style: TextStyle(fontSize: 16, color: subTextColor),
                                ),
                                const SizedBox(height: 40),
                                SizedBox(
                                  width: 320,
                                  child: CupertinoTextField(
                                    controller: emailController,
                                    placeholder: 'Email',
                                    style: TextStyle(color: textColor),
                                    placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
                                    padding: const EdgeInsets.all(16),
                                    clearButtonMode: OverlayVisibilityMode.editing,
                                    keyboardType: TextInputType.emailAddress,
                                    prefix: Padding(
                                      padding: const EdgeInsets.only(left: 12),
                                      child: Icon(CupertinoIcons.mail, color: theme.primaryColor),
                                    ),
                                    decoration: BoxDecoration(
                                      color: CupertinoColors.systemFill.resolveFrom(context),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 30),
                                SizedBox(
                                  width: 320,
                                  child: CupertinoButton.filled(
                                    borderRadius: BorderRadius.circular(15),
                                    // 🛠️ Disable button while loading
                                    onPressed: _isLoading ? null : _handleResetPassword,
                                    child: _isLoading
                                        ? const CupertinoActivityIndicator(color: Colors.white)
                                        : const Text('Reset Password', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ),
                                const SizedBox(height: 40),
                                // 🛠️ Return icon for easier navigation
                                CupertinoButton(
                                  child: Text("Back to Sign In", style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.w600)),
                                  onPressed: () => Navigator.pop(context),
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}