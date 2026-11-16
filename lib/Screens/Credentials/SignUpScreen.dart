import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; //  Added for Status Bar
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server/gmail.dart';

import '../../Provider/SignUpProvider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider
import '../../HomeScreen.dart';
import 'package:snap_quest/uiHelper.dart';

import '../../SupabaseService.dart';
import '../../TermsScreen.dart';

class SignUpScreen extends StatefulWidget {
  @override
  State<SignUpScreen> createState() => SignUpScreenState();
}

class SignUpScreenState extends State<SignUpScreen> {
  bool _obscurePassword = true;
  bool _obscurePassword2 = true;
  bool check = false;

  File? profileImage;
  final ImagePicker picker = ImagePicker();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final otpController = TextEditingController();
  final usernameController = TextEditingController();

  String? _generatedOtp;
  bool _isSendingOtp = false;
  bool _otpSent = false;
  bool _isVerifyingOtp = false;
  bool? _isOtpValid;
  Timer? _debounce;
  bool _isCheckingUsername = false;
  bool? _isUsernameAvailable;

  @override
  void initState() {
    super.initState();
    emailController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    otpController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onUsernameChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _isUsernameAvailable = null;
        _isCheckingUsername = false;
      });
      return;
    }
    setState(() {
      _isCheckingUsername = true;
      _isUsernameAvailable = null;
    });
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final isAvailable = await SupabaseService().isUsernameAvailable(value);
      if (mounted) {
        setState(() {
          _isUsernameAvailable = isAvailable;
          _isCheckingUsername = false;
        });
      }
    });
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

  Future<void> pickImage() async {
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => profileImage = File(pickedFile.path));
    }
  }

  Future<void> sendOtpEmail() async {
    setState(() {
      _isSendingOtp = true;
      _otpSent = false;
    });
    _generatedOtp = (Random().nextInt(900000) + 100000).toString();
    const username = 'bilalrana2003test@gmail.com';
    const password = 'lzwtubpdnlnoepct';
    final smtpServer = gmail(username, password);
    final message = Message()
      ..from = const Address(username, 'Snap Quest')
      ..recipients.add(emailController.text.trim())
      ..subject = 'Verification Code'
      ..text = 'Your verification code is $_generatedOtp';
    try {
      await send(message, smtpServer);
      if (!mounted) return;
      setState(() => _otpSent = true);
      showCupertinoMessage(context, "Success", "OTP sent successfully to your email.");
    } catch (e) {
      if (!mounted) return;
      showCupertinoMessage(context, "Error", "Failed to send OTP. Check your connection.");
    } finally {
      if (mounted) setState(() => _isSendingOtp = false);
    }
  }

  Future<void> verifyOtpAuto(String value) async {
    if (value.length != 6) {
      setState(() => _isOtpValid = null);
      return;
    }
    setState(() {
      _isVerifyingOtp = true;
      _isOtpValid = null;
    });
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() {
      _isOtpValid = value == _generatedOtp;
      _isVerifyingOtp = false;
    });
  }

  bool get canSignUp =>
      nameController.text.isNotEmpty &&
          usernameController.text.isNotEmpty &&
          _isUsernameAvailable == true &&
          emailController.text.isNotEmpty &&
          passwordController.text.isNotEmpty &&
          passwordController.text == confirmPasswordController.text &&
          check &&
          _isOtpValid == true;

  @override
  Widget build(BuildContext context) {
    //  Theme Resolution
    final theme = CupertinoTheme.of(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final isDark = theme.brightness == Brightness.dark;
    final signUpProvider = Provider.of<SignUpProvider>(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: CupertinoPageScaffold(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xffe0c3fc), Color(0xff8ec5fc)]),
          ),
          child: Column(
            children: [
              const SizedBox(height: 60),
              Padding(
                padding: const EdgeInsets.only(right: 60, top: 13),
                child: Row(
                  children: [
                    CupertinoButton(
                      child: const Icon(CupertinoIcons.back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text('Snap Quest',
                            style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    //  Pull background from Theme Provider
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        Text("Create Account",
                            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor)),
                        const SizedBox(height: 20),

                        GestureDetector(
                          onTap: pickImage,
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                            backgroundImage: profileImage != null ? FileImage(profileImage!) : null,
                            child: profileImage == null
                                ? Icon(Icons.add_a_photo, size: 30, color: CupertinoColors.systemGrey.resolveFrom(context))
                                : null,
                          ),
                        ),
                        const SizedBox(height: 30),

                        UiHelper().customTextField(
                          icon: const Icon(CupertinoIcons.person),
                          controller: nameController,
                          hint: "Name",
                        ),
                        const SizedBox(height: 15),

                        UiHelper().customTextFieldUsername(
                          icon: const Icon(CupertinoIcons.at),
                          controller: usernameController,
                          hint: "Username",
                          onChanged: _onUsernameChanged,
                          suffix: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: _isCheckingUsername
                                ? const CupertinoActivityIndicator(radius: 8)
                                : _isUsernameAvailable == true
                                ? const Icon(CupertinoIcons.check_mark_circled_solid, color: CupertinoColors.activeGreen, size: 20)
                                : _isUsernameAvailable == false
                                ? const Icon(CupertinoIcons.clear_circled_solid, color: CupertinoColors.destructiveRed, size: 20)
                                : const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 15),

                        SizedBox(
                          width: 300,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: UiHelper().customTextField(
                                  icon: const Icon(CupertinoIcons.mail),
                                  controller: emailController,
                                  hint: "Email",
                                  width: double.infinity,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: CupertinoButton.filled(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  onPressed: (emailController.text.contains('@') && !_otpSent) ? sendOtpEmail : null,
                                  child: _isSendingOtp
                                      ? const CupertinoActivityIndicator(color: Colors.white)
                                      : Text(_otpSent ? "Sent" : "Code", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (_otpSent) ...[
                          const SizedBox(height: 15),
                          SizedBox(
                            width: 300,
                            child: UiHelper().customTextFieldOtp(
                              hint: "Enter OTP",
                              controller: otpController,
                              width: double.infinity,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              onChanged: verifyOtpAuto,
                              icon: const Icon(CupertinoIcons.lock_shield),
                              suffix: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _isVerifyingOtp
                                    ? const CupertinoActivityIndicator()
                                    : _isOtpValid == true
                                    ? const Icon(CupertinoIcons.check_mark_circled_solid, color: Colors.green)
                                    : _isOtpValid == false
                                    ? const Icon(CupertinoIcons.clear_circled_solid, color: Colors.red)
                                    : null,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 15),
                        UiHelper().customTextField(
                          icon: const Icon(CupertinoIcons.lock),
                          controller: passwordController,
                          hint: "Password",
                          obscurePassword: _obscurePassword,
                          obscureCheck: true,
                          onSuffixIconTap: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        const SizedBox(height: 15),
                        UiHelper().customTextField(
                          icon: const Icon(CupertinoIcons.lock),
                          controller: confirmPasswordController,
                          hint: "Confirm Password",
                          obscurePassword: _obscurePassword2,
                          obscureCheck: true,
                          onSuffixIconTap: () => setState(() => _obscurePassword2 = !_obscurePassword2),
                        ),

                        const SizedBox(height: 15),
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Row(
                            children: [
                              CupertinoCheckbox(
                                value: check,
                                activeColor: theme.primaryColor,
                                onChanged: (v) => setState(() => check = v!),
                              ),
                              Text("Agree to ", style: TextStyle(color: textColor)),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                child: Text("Terms & Conditions", style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold)),
                                onPressed: () {
                                  Navigator.push(context, UiHelper().slideInFromRight(const TermsScreen()));
                                },
                              )
                            ],
                          ),
                        ),

                        const SizedBox(height: 30),

                        SizedBox(
                          width: 300,
                          child: CupertinoButton.filled(
                            onPressed: (canSignUp && !signUpProvider.isLoading)
                                ? () async {
                              FocusManager.instance.primaryFocus?.unfocus();
                              await signUpProvider.signUp(
                                name: nameController.text,
                                email: emailController.text,
                                username: usernameController.text.trim(),
                                password: passwordController.text,
                                profilePic: profileImage,
                              );
                              if (!mounted) return;
                              if (signUpProvider.error == null) {
                                Navigator.pushReplacement(context, CupertinoPageRoute(builder: (_) => HomeScreen()));
                              } else {
                                showCupertinoMessage(context, "Sign Up Failed", signUpProvider.error!);
                              }
                            }
                                : null,
                            child: signUpProvider.isLoading
                                ? const CupertinoActivityIndicator(color: Colors.white)
                                : const Text("Sign Up", style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}