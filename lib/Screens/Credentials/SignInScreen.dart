import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/SignInProvider.dart';
import 'package:snap_quest/Screens/Credentials/ForgetPassword.dart';
import 'package:snap_quest/HomeScreen.dart';
import 'package:snap_quest/Screens/Credentials/SignUpScreen.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart'; //  Added ThemeProvider

class SignInScreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => SignInScreenState();
}

class SignInScreenState extends State<SignInScreen> {
  bool _obscurePassword = true;
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showCupertinoMessage(BuildContext context, String title, String message) {
    final textColor = CupertinoColors.label.resolveFrom(context);
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title, style: TextStyle(color: textColor)),
        content: Text(message, style: TextStyle(color: textColor)),
        actions: [
          CupertinoDialogAction(
            child: const Text("OK"),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    //  Theme Injection
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final signInProvider = Provider.of<SignInProvider>(context);

    final textColor = CupertinoColors.label.resolveFrom(context);
    final subTextColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final isDark = theme.brightness == Brightness.dark;
    final height = MediaQuery.of(context).size.height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      //  Dynamic status bar icons
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: CupertinoPageScaffold(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      //Deep Blue
                      Color(0xffe0c3fc),
                      Color(0xff8ec5fc),
                      // Sharp Eye Eagle
                      // Color(0xff9890e3),
                      // Color(0xffb1f4cf),
                    ])
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: height * .25,
                      width: double.infinity,
                      child: const Center(
                        child: Text(
                          'Snap Quest',
                          style: TextStyle(
                            fontSize: 32,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(30),
                          topRight: Radius.circular(30),
                        ),
                        child: Container(
                          //  Pulls from Theme Builder
                          color: theme.scaffoldBackgroundColor,
                          width: double.infinity,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                const SizedBox(height: 30),
                                Text(
                                  'Welcome Back',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Enter your details below',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: subTextColor,
                                  ),
                                ),
                                const SizedBox(height: 30),

                                // Email Field
                                SizedBox(
                                  width: 320,
                                  child: CupertinoTextField(
                                    placeholder: 'Email',
                                    controller: emailController,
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
                                const SizedBox(height: 20),

                                // Password Field
                                SizedBox(
                                  width: 320,
                                  child: CupertinoTextField(
                                    controller: passwordController,
                                    placeholder: 'Password',
                                    style: TextStyle(color: textColor),
                                    placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
                                    obscureText: _obscurePassword,
                                    padding: const EdgeInsets.all(16),
                                    prefix: Padding(
                                      padding: const EdgeInsets.only(left: 12),
                                      child: Icon(CupertinoIcons.lock, color: theme.primaryColor),
                                    ),
                                    suffix: GestureDetector(
                                      onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                                      child: Padding(
                                        padding: const EdgeInsets.only(right: 12),
                                        child: Icon(
                                          _obscurePassword ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                                          color: CupertinoColors.systemGrey,
                                        ),
                                      ),
                                    ),
                                    decoration: BoxDecoration(
                                      color: CupertinoColors.systemFill.resolveFrom(context),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 15),

                                // Forget Password
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 40),
                                    child: CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      child: const Text('Forget Password?', style: TextStyle(fontSize: 14)),
                                      onPressed: () {
                                        Navigator.push(context, CupertinoPageRoute(builder: (context) => ForgetPassword()));
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Sign In Button
                                SizedBox(
                                  width: 320,
                                  child: CupertinoButton.filled(
                                    borderRadius: BorderRadius.circular(15),
                                    onPressed: (!signInProvider.isLoading)
                                        ? () async {
                                      //  VALIDATION CHECK
                                      if (emailController.text.trim().isEmpty || passwordController.text.trim().isEmpty) {
                                        showCupertinoMessage(
                                            context,
                                            "Fields Required",
                                            "Please fill both the fields"
                                        );
                                        return; // Stop execution here
                                      }
                                      FocusManager.instance.primaryFocus?.unfocus();

                                      // Existing Sign-In Logic
                                      await signInProvider.signIn(
                                        emailController.text.trim(),
                                        passwordController.text.trim(),
                                      );

                                      if (!mounted) return;
                                      if (signInProvider.error == null) {
                                        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                                          CupertinoPageRoute(builder: (context) =>  HomeScreen()),
                                              (route) => false,
                                        );
                                      } else {
                                        showCupertinoMessage(context, "Sign In Failed", signInProvider.error!);
                                      }
                                    }
                                        : null,
                                    child: signInProvider.isLoading
                                        ? const CupertinoActivityIndicator(color: Colors.white)
                                        : const Text("Sign In", style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Create Account Button (Themed Outline)
                                SizedBox(
                                  width: 320,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: theme.primaryColor, width: 1.5),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: CupertinoButton(
                                      onPressed: () {
                                        Navigator.push(context, CupertinoPageRoute(builder: (context) => SignUpScreen()));
                                      },
                                      child: Text(
                                        'Create new account',
                                        style: TextStyle(
                                          color: theme.primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 40),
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