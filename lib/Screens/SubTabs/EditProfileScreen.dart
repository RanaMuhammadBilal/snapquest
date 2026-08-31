import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../Provider/ProfileProvider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider
import '../../SupabaseService.dart';
import '../../UiHelper.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> currentProfile;

  const EditProfileScreen({Key? key, required this.currentProfile}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _usernameController;
  late TextEditingController _bioController;

  bool _isCheckingUsername = false;
  bool? _isUsernameAvailable;
  Timer? _debounce;
  bool _isSaving = false;
  bool _hasChanges = false;
  final UiHelper _uiHelper = UiHelper();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentProfile['name'] ?? '');
    _usernameController = TextEditingController(text: widget.currentProfile['username'] ?? '');
    _bioController = TextEditingController(text: widget.currentProfile['bio'] ?? '');

    _nameController.addListener(_checkForChanges);
    _usernameController.addListener(_checkForChanges);
    _bioController.addListener(_checkForChanges);
  }

  @override
  void dispose() {
    _nameController.removeListener(_checkForChanges);
    _usernameController.removeListener(_checkForChanges);
    _bioController.removeListener(_checkForChanges);
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  // 🛠️ 1. FIXED USERNAME LOGIC
  void _onUsernameChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _isUsernameAvailable = null;
        _isCheckingUsername = false;
      });
      return;
    }

    // If the user types their current username, it's automatically theirs and valid!
    if (value == widget.currentProfile['username']) {
      if (_debounce?.isActive ?? false) _debounce!.cancel();
      setState(() {
        _isUsernameAvailable = true;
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

  Future<File?> _cropImage(File imageFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Move and Scale',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: true,
          cropStyle: CropStyle.circle,
          aspectRatioPresets: [CropAspectRatioPreset.square],
        ),
        IOSUiSettings(
          title: 'Move and Scale',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          cropStyle: CropStyle.circle,
          aspectRatioPresets: [CropAspectRatioPreset.square],
        ),
      ],
    );
    if (croppedFile != null) return File(croppedFile.path);
    return null;
  }

  Future<void> _processProfilePicture(File rawFile) async {
    final File? croppedFile = await _cropImage(rawFile);
    if (croppedFile != null && mounted) {
      showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (context) => const Center(child: CupertinoActivityIndicator(radius: 20)),
      );
      final success = await Provider.of<ProfileProvider>(context, listen: false)
          .updateProfilePicture(croppedFile, context);
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (success && mounted) {
        _uiHelper.showCustomSnackBar(context, "Profile picture updated! 🎉");
      }
    }
  }

  void _showEditActionSheet() {
    final textColor = CupertinoColors.label.resolveFrom(context);
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) => CupertinoActionSheet(
        title: const Text('Change Profile Photo', style: TextStyle(fontSize: 13)),
        actions: <CupertinoActionSheetAction>[
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context);
              final File? capturedFile = await Navigator.push(context, CupertinoPageRoute(builder: (context) => const AvatarCameraScreen()));
              if (capturedFile != null) await _processProfilePicture(capturedFile);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.camera, color: textColor, size: 22),
                const SizedBox(width: 8),
                Text('Take Picture', style: TextStyle(color: textColor, fontSize: 18)),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context);
              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(source: ImageSource.gallery);
              if (image != null) await _processProfilePicture(File(image.path));
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo, color: textColor, size: 22),
                const SizedBox(width: 8),
                Text('Choose from Gallery', style: TextStyle(color: textColor, fontSize: 18)),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: CupertinoColors.destructiveRed.resolveFrom(context), fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  void _checkForChanges() {
    final initialName = (widget.currentProfile['name'] ?? '').toString();
    final initialUsername = (widget.currentProfile['username'] ?? '').toString();
    final initialBio = (widget.currentProfile['bio'] ?? '').toString();
    final hasChanged = _nameController.text != initialName || _usernameController.text != initialUsername || _bioController.text != initialBio;
    if (_hasChanges != hasChanged) setState(() => _hasChanges = hasChanged);
  }

  // 🛠️ 2. CHECK IF WE CAN SAVE
  bool get canSave =>
      _hasChanges &&
          !_isCheckingUsername &&
          _isUsernameAvailable != false && // Fails if explicit false (taken)
          _nameController.text.trim().isNotEmpty &&
          _usernameController.text.trim().isNotEmpty;

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    final success = await Provider.of<ProfileProvider>(context, listen: false).updateProfile(
      name: _nameController.text.trim(),
      username: _usernameController.text.trim().toLowerCase(),
      bio: _bioController.text.trim(),
    );
    if (mounted) {
      setState(() => _isSaving = false);
      if (success) Navigator.pop(context);
      else _uiHelper.showCustomSnackBar(context, "Failed to update profile. Username might be taken.");
    }
  }

  Future<bool?> _showDiscardDialog() {
    final textColor = CupertinoColors.label.resolveFrom(context);
    return showCupertinoDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => CupertinoAlertDialog(
        title: Text("Discard Changes?", style: TextStyle(color: textColor)),
        content: Text("You have unsaved changes. Are you sure you want to discard them?", style: TextStyle(color: textColor)),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(dialogContext, false), child: const Text("No")),
          CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(dialogContext, true), child: const Text("Discard")),
        ],
      ),
    );
  }

  void _confirmDeleteAccount() {
    final textColor = CupertinoColors.label.resolveFrom(context);
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text("Delete Account", style: TextStyle(color: CupertinoColors.destructiveRed.resolveFrom(context))),
        content: Text(
          "Are you sure you want to permanently delete your account? This action cannot be undone, and all your data will be lost.",
          style: TextStyle(color: textColor),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text("Cancel"),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              // Show loading overlay
              showCupertinoDialog(
                context: this.context,
                barrierDismissible: false,
                builder: (c) => const Center(child: CupertinoActivityIndicator(radius: 20)),
              );
              
              final success = await SupabaseService().deleteAccount(this.context);
              
              if (mounted) {
                Navigator.pop(this.context); // Remove loading
                if (!success) {
                  _uiHelper.showCustomSnackBar(this.context, "Failed to delete account. Please try again.");
                }
              }
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  Widget _buildBioField(ThemeProvider tp) {
    final textColor = CupertinoColors.label.resolveFrom(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: double.infinity,
          child: CupertinoTextField(
            controller: _bioController,
            placeholder: "Write something about yourself...",
            style: TextStyle(color: textColor),
            placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
            maxLines: 4, maxLength: 150,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            prefix: Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 65),
              child: Icon(Iconsax.user_octagon, color: tp.currentThemeType == ThemeModeType.custom ? tp.customIconColor : CupertinoColors.systemGrey),
            ),
            decoration: BoxDecoration(
              color: CupertinoColors.systemFill.resolveFrom(context),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _bioController,
          builder: (context, value, child) {
            final int currentLength = value.text.length;
            return Text("$currentLength / 150", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: currentLength >= 150 ? CupertinoColors.destructiveRed : CupertinoColors.systemGrey));
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = CupertinoTheme.of(context);
    final tp = Provider.of<ThemeProvider>(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final subHeaderColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (bool didPop, dynamic) async {
        if (didPop) return;
        final shouldDiscard = await _showDiscardDialog();
        if (shouldDiscard == true) { setState(() => _hasChanges = false); if (mounted) Navigator.pop(context); }
      },
      child: CupertinoPageScaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        navigationBar: CupertinoNavigationBar(
          previousPageTitle: 'Profile',
          middle: Text("Edit Profile", style: TextStyle(color: textColor)),
          backgroundColor: theme.scaffoldBackgroundColor,
          border: null,
          trailing: _isSaving
              ? const CupertinoActivityIndicator()
              : CupertinoButton(
            padding: EdgeInsets.zero,
            // 🛠️ 3. USE THE NEW 'canSave' VARIABLE HERE
            onPressed: canSave ? _handleSave : null,
            child: Text("Save", style: TextStyle(fontWeight: FontWeight.bold, color: canSave ? theme.primaryColor : CupertinoColors.systemGrey)),
          ),
        ),
        child: SafeArea(
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _showEditActionSheet,
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
                            backgroundImage: widget.currentProfile['avatar_url'] != null ? NetworkImage(widget.currentProfile['avatar_url']) : null,
                            child: widget.currentProfile['avatar_url'] == null ? Icon(CupertinoIcons.person, size: 50, color: subHeaderColor) : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: _showEditActionSheet,
                          child: Text("Change Photo", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: theme.primaryColor)),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text("NAME", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: subHeaderColor))),
                  _uiHelper.customTextField(
                    icon: Icon(Iconsax.user, color: tp.currentThemeType == ThemeModeType.custom ? tp.customIconColor : subHeaderColor),
                    controller: _nameController, hint: "Your Name", width: double.infinity,
                  ),
                  const SizedBox(height: 20),
                  Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text("USERNAME", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: subHeaderColor))),
                  UiHelper().customTextFieldUsername(
                    icon: const Icon(CupertinoIcons.at),
                    controller: _usernameController,
                    hint: "Username",
                    width: double.infinity,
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
                  const SizedBox(height: 20),
                  Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text("BIO", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: subHeaderColor))),
                  _buildBioField(tp),
                  const SizedBox(height: 40),
                  
                  // 🛠️ DELETE ACCOUNT SECTION
                  Center(
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      color: CupertinoColors.destructiveRed.resolveFrom(context).withValues(alpha: 0.1),
                      onPressed: () => _confirmDeleteAccount(),
                      child: Text(
                        "Delete Account",
                        style: TextStyle(
                          color: CupertinoColors.destructiveRed.resolveFrom(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AvatarCameraScreen extends StatefulWidget {
  const AvatarCameraScreen({super.key});
  @override
  State<AvatarCameraScreen> createState() => _AvatarCameraScreenState();
}

class _AvatarCameraScreenState extends State<AvatarCameraScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  int _selectedCameraIndex = 0;
  bool _hasPermissions = false;
  FlashMode _flashMode = FlashMode.off;
  bool _isFlipping = false;
  bool _showFilters = false;
  bool _isBeautyMode = false;
  int _selectedFilterIndex = 0;

  final List<Map<String, dynamic>> _filters = [
    {"name": "Normal", "matrix": <double>[1.0,0.0,0.0,0.0,0.0, 0.0,1.0,0.0,0.0,0.0, 0.0,0.0,1.0,0.0,0.0, 0.0,0.0,0.0,1.0,0.0]},
    {"name": "Vivid", "matrix": <double>[1.2,0.0,0.0,0.0,0.0, 0.0,1.2,0.0,0.0,0.0, 0.0,0.0,1.2,0.0,0.0, 0.0,0.0,0.0,1.0,0.0]},
    {"name": "B&W", "matrix": <double>[0.21,0.72,0.07,0.0,0.0, 0.21,0.72,0.07,0.0,0.0, 0.21,0.72,0.07,0.0,0.0, 0.0,0.0,0.0,1.0,0.0]},
    {"name": "Warm", "matrix": <double>[1.2,0.0,0.0,0.0,10.0, 0.0,1.0,0.0,0.0,0.0, 0.0,0.0,0.8,0.0,0.0, 0.0,0.0,0.0,1.0,0.0]},
    {"name": "Cool", "matrix": <double>[0.8,0.0,0.0,0.0,0.0, 0.0,0.9,0.0,0.0,0.0, 0.0,0.0,1.3,0.0,0.0, 0.0,0.0,0.0,1.0,0.0]},
  ];

  @override
  void initState() { super.initState(); _initializePermissionsAndSetup(); }

  Future<void> _initializePermissionsAndSetup() async {
    await Permission.camera.request();
    final hasCamera = await Permission.camera.isGranted;
    if (hasCamera) { if (mounted) setState(() => _hasPermissions = true); await _initCamera(); }
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras == null || _cameras!.isEmpty) return;
    _selectedCameraIndex = _cameras!.length > 1 ? 1 : 0;
    final controller = CameraController(_cameras![_selectedCameraIndex], ResolutionPreset.high, enableAudio: false);
    try { await controller.initialize(); await controller.setFlashMode(_flashMode); if (mounted) setState(() { _cameraController = controller; }); }
    catch (e) { debugPrint("Camera Init Error: $e"); }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2 || _isFlipping) return;
    setState(() => _isFlipping = true);
    final oldController = _cameraController;
    _cameraController = null;
    await oldController?.dispose();
    await Future.delayed(const Duration(milliseconds: 400));
    _selectedCameraIndex = _selectedCameraIndex == 0 ? 1 : 0;
    final newController = CameraController(_cameras![_selectedCameraIndex], ResolutionPreset.high, enableAudio: false);
    await newController.initialize();
    try { await newController.setFlashMode(_flashMode); } catch (_) {}
    if (mounted) setState(() { _cameraController = newController; _isFlipping = false; });
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    FlashMode nextMode = _flashMode == FlashMode.off ? FlashMode.auto : (_flashMode == FlashMode.auto ? FlashMode.always : FlashMode.off);
    try { await _cameraController!.setFlashMode(nextMode); setState(() => _flashMode = nextMode); } catch (_) {}
  }

  Future<void> _takePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      final XFile photo = await _cameraController!.takePicture();
      File imageFile = File(photo.path);
      if (_selectedCameraIndex == 1) imageFile = await _flipImageHorizontally(imageFile);
      if (mounted) Navigator.pop(context, imageFile);
    } catch (e) { debugPrint("Take Photo Error: $e"); }
  }

  Future<File> _flipImageHorizontally(File inputFile) async {
    final bytes = await inputFile.readAsBytes();
    final codec = await instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(-1, 1);
    canvas.drawImage(image, Offset(-image.width.toDouble(), 0), Paint());
    final flippedImage = await recorder.endRecording().toImage(image.width, image.height);
    final flippedBytes = await flippedImage.toByteData(format: ImageByteFormat.png);
    final tempDir = await Directory.systemTemp.createTemp('flipped_');
    final flippedFile = File('${tempDir.path}/avatar_snap.jpg');
    await flippedFile.writeAsBytes(flippedBytes!.buffer.asUint8List());
    return flippedFile;
  }

  Widget _buildSidebarTool(IconData icon, String label, VoidCallback onTap, {bool active = false}) {
    return Column(
      children: [
        CupertinoButton(
          padding: EdgeInsets.zero, onPressed: onTap,
          child: ClipOval(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(height: 50, width: 50, color: active ? Colors.white : Colors.black26, child: Icon(icon, color: active ? Colors.black : Colors.white, size: 24)))),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPermissions) return const CupertinoPageScaffold(backgroundColor: Colors.black, child: Center(child: Text("Camera permission required", style: TextStyle(color: Colors.white))));
    final tp = Provider.of<ThemeProvider>(context);
    final primaryColor = CupertinoTheme.of(context).primaryColor;

    Widget baseCameraLayer = Container(color: Colors.black);
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      baseCameraLayer = SizedBox.expand(child: ClipRect(child: FittedBox(fit: BoxFit.cover, child: SizedBox(width: _cameraController!.value.previewSize?.height ?? 1, height: _cameraController!.value.previewSize?.width ?? 1, child: CameraPreview(_cameraController!)))));
    }

    if (_isBeautyMode) {
      baseCameraLayer = Stack(fit: StackFit.expand, children: [
        baseCameraLayer,
        Opacity(opacity: 0.45, child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
            child: ColorFiltered(colorFilter: const ColorFilter.matrix(<double>[1.2,0.0,0.0,0.0,20.0,0.0,1.2,0.0,0.0,20.0,0.0,0.0,1.3,0.0,30.0,0.0,0.0,0.0,1.0,0.0]), child: baseCameraLayer))),
      ]);
    }
    baseCameraLayer = ColorFiltered(colorFilter: ColorFilter.matrix(_filters[_selectedFilterIndex]["matrix"]), child: baseCameraLayer);

    return CupertinoPageScaffold(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          baseCameraLayer,
          if (_isFlipping) BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(color: Colors.black26)),
          Positioned(top: 50, left: 20, right: 20, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 28))])),
          if (!_showFilters) Positioned(right: 15, top: 120, child: Column(children: [_buildSidebarTool(Iconsax.magicpen_copy, "Filters", () => setState(() => _showFilters = true)), _buildSidebarTool(Iconsax.star_1_copy, "Beauty", () => setState(() => _isBeautyMode = !_isBeautyMode), active: _isBeautyMode)])),
          if (!_showFilters) Positioned(bottom: 40, left: 30, right: 30, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            GestureDetector(onTap: _switchCamera, child: const Icon(Iconsax.camera_copy, color: Colors.white, size: 32)),
            GestureDetector(onTap: _takePhoto, child: Container(height: 80, width: 80, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)), child: Center(child: Container(height: 60, width: 60, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))))),
            GestureDetector(onTap: _toggleFlash, child: Icon(_flashMode == FlashMode.auto ? Icons.flash_auto : (_flashMode == FlashMode.always ? Icons.flash_on : Icons.flash_off), color: Colors.white, size: 32)),
          ])),
          if (_showFilters) Positioned(bottom: 40, left: 0, right: 0, child: Column(children: [
            SizedBox(height: 100, child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: _filters.length, itemBuilder: (context, i) => GestureDetector(onTap: () => setState(() => _selectedFilterIndex = i),
                child: Container(margin: const EdgeInsets.symmetric(horizontal: 10), child: Column(children: [CircleAvatar(radius: 30, backgroundColor: _selectedFilterIndex == i ? Colors.white : Colors.white24, child: Text(_filters[i]["name"][0], style: const TextStyle(color: Colors.black))), const SizedBox(height: 4), Text(_filters[i]["name"], style: const TextStyle(color: Colors.white, fontSize: 12))]))))),
            CupertinoButton(child: Text("Done", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)), onPressed: () => setState(() => _showFilters = false)),
          ])),
        ],
      ),
    );
  }
}