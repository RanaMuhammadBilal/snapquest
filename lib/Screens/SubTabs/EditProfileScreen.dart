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
import '../../UiHelper.dart';

// ============================================================================
// 🛠️ NEW: PREMIUM EDIT PROFILE SCREEN (FIXED)
// ============================================================================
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

  bool _isSaving = false;
  bool _hasChanges = false;
  final UiHelper _uiHelper = UiHelper();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentProfile['name'] ?? '');
    _usernameController = TextEditingController(text: widget.currentProfile['username'] ?? '');
    _bioController = TextEditingController(text: widget.currentProfile['bio'] ?? '');

    // 🛠️ Listeners check every single keystroke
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
  // 🛠️ Instagram-Style Circular Cropper
  // 🛠️ Instagram-Style Circular Cropper (Updated for image_cropper v5+)
  Future<File?> _cropImage(File imageFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      // 🛠️ The cropStyle and aspectRatioPresets are now configured inside uiSettings!
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Move and Scale',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: true,
          cropStyle: CropStyle.circle, // 👈 Moved here for Android
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
        ),
        IOSUiSettings(
          title: 'Move and Scale',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          cropStyle: CropStyle.circle, // 👈 Moved here for iOS
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
        ),
      ],
    );

    if (croppedFile != null) {
      return File(croppedFile.path);
    }
    return null;
  }

  // 🛠️ Central processing function
  // 🛠️ Central processing function
  Future<void> _processProfilePicture(File rawFile) async {
    final File? croppedFile = await _cropImage(rawFile);

    if (croppedFile != null && mounted) {
      // 1. Show saving indicator (Pushed to Root Navigator by default)
      showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true, // 👈 Explicitly use root
        builder: (context) => const Center(child: CupertinoActivityIndicator(radius: 20)),
      );

      // 2. Upload to Supabase
      final success = await Provider.of<ProfileProvider>(context, listen: false)
          .updateProfilePicture(croppedFile, context);

      // 3. Hide saving indicator by popping the ROOT Navigator!
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // 👈 THIS IS THE FIX
      }

      // 4. Show Success message
      if (success && mounted) {
        _uiHelper.showCustomSnackBar(context, "Profile picture updated! 🎉");
        /*Navigator.pop(context);*/
      }
    }
  }

  void _showEditActionSheet() {
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) => CupertinoActionSheet(
        title: const Text(
          'Change Profile Photo',
          style: TextStyle(fontSize: 13, color: CupertinoColors.systemGrey),
        ),
        actions: <CupertinoActionSheetAction>[
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context); // Close sheet

              // Launch our custom Full-Screen Camera
              final File? capturedFile = await Navigator.push(
                context,
                CupertinoPageRoute(builder: (context) => const AvatarCameraScreen()),
              );

              if (capturedFile != null) {
                await _processProfilePicture(capturedFile);
              }
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.camera, color: Colors.black, size: 22),
                SizedBox(width: 8),
                Text('Take Picture', style: TextStyle(color: Colors.black, fontSize: 18)),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context); // Close sheet

              // Native Gallery Picker
              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(source: ImageSource.gallery);

              if (image != null) {
                await _processProfilePicture(File(image.path));
              }
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo, color: Colors.black, size: 22),
                SizedBox(width: 8),
                Text('Choose from Gallery', style: TextStyle(color: Colors.black, fontSize: 18)),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  // 🛠️ Bulletproof check to enable/disable the Save button
  void _checkForChanges() {
    // Force everything to a guaranteed String format to prevent type mismatches
    final initialName = (widget.currentProfile['name'] ?? '').toString();
    final initialUsername = (widget.currentProfile['username'] ?? '').toString();
    final initialBio = (widget.currentProfile['bio'] ?? '').toString();

    final currentName = _nameController.text;
    final currentUsername = _usernameController.text;
    final currentBio = _bioController.text;

    final hasChanged = currentName != initialName ||
        currentUsername != initialUsername ||
        currentBio != initialBio;

    if (_hasChanges != hasChanged) {
      setState(() {
        _hasChanges = hasChanged;
      });
    }
  }

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    if (_nameController.text.isEmpty || _usernameController.text.isEmpty) {
      _uiHelper.showCustomSnackBar(context, "Name and Username cannot be empty!");
      return;
    }

    setState(() => _isSaving = true);

    final success = await Provider.of<ProfileProvider>(context, listen: false).updateProfile(
      name: _nameController.text.trim(),
      username: _usernameController.text.trim().toLowerCase(),
      bio: _bioController.text.trim(),
    );

    if (mounted) {
      setState(() => _isSaving = false);

      if (success) {
        Navigator.pop(context);
      } else {
        _uiHelper.showCustomSnackBar(context, "Failed to update profile. Username might be taken.");
      }
    }
  }

  // 🛠️ FIXED: Safely handles the Discard Popup without causing a Black Screen
  Future<bool?> _showDiscardDialog() {
    return showCupertinoDialog<bool>(
      context: context,
      // Pass dialogContext to avoid confusing the navigation stack
      builder: (BuildContext dialogContext) => CupertinoAlertDialog(
        title: const Text("Discard Changes?"),
        content: const Text("You have unsaved changes. Are you sure you want to discard them?"),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            // Pass 'false' back to say "Don't discard"
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("No"),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            // Pass 'true' back to say "Yes, discard"
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Discard"),
          ),
        ],
      ),
    );
  }

  Widget _buildBioField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end, // Aligns the counter to the right
      children: [
        SizedBox(
          width: double.infinity,
          child: CupertinoTextField(
            controller: _bioController,
            placeholder: "Write something about yourself...",
            maxLines: 4,
            maxLength: 150,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            prefix: const Padding(
              padding: EdgeInsets.only(left: 8, bottom: 65),
              child: Icon(Iconsax.user_octagon, color: CupertinoColors.systemGrey),
            ),
            decoration: BoxDecoration(
              color: CupertinoColors.systemGrey6,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // 🛠️ LIVE CHARACTER COUNTER
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _bioController,
          builder: (context, value, child) {
            final int currentLength = value.text.length;
            final bool isAtLimit = currentLength >= 150;

            return Text(
              "$currentLength / 150",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                // Turns red if they hit the limit, stays grey otherwise
                color: isAtLimit ? CupertinoColors.destructiveRed : CupertinoColors.systemGrey,
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges, // Allow normal back button if no changes were made
      onPopInvokedWithResult: (bool didPop, dynamic) async {
        if (didPop) return; // If it popped normally, do nothing

        // If changes exist, pause and show our safe dialog
        final shouldDiscard = await _showDiscardDialog();

        if (shouldDiscard == true) {
          // Tell PopScope it's safe to pop now
          setState(() {
            _hasChanges = false;
          });
          if (mounted) {
            // Pop the actual screen now that the dialog is gone
            Navigator.pop(context);
          }
        }
      },
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemBackground,
        navigationBar: CupertinoNavigationBar(
          previousPageTitle: 'Profile',
          middle: const Text("Edit Profile"),
          trailing: _isSaving
              ? const CupertinoActivityIndicator()
              : CupertinoButton(
            padding: EdgeInsets.zero,
            // 🛠️ Disable the button by passing null if no changes exist
            onPressed: _hasChanges ? _handleSave : null,
            child: Text(
              "Save",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                // Make it grey if disabled, blue if enabled
                color: _hasChanges ? CupertinoColors.activeBlue : CupertinoColors.systemGrey,
              ),
            ),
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

                  // --- PROFILE PICTURE PREVIEW ---
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: (){
                            _showEditActionSheet();
                          },
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: CupertinoColors.systemGrey5,
                            backgroundImage: widget.currentProfile['avatar_url'] != null
                                ? NetworkImage(widget.currentProfile['avatar_url'])
                                : null,
                            child: widget.currentProfile['avatar_url'] == null
                                ? const Icon(CupertinoIcons.person, size: 50, color: Colors.grey)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () {_showEditActionSheet();},
                          child: const Text("Change Photo", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // --- TEXT FIELDS ---
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text("NAME", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: CupertinoColors.systemGrey)),
                  ),
                  _uiHelper.customTextField(
                    icon: const Icon(Iconsax.user, color: CupertinoColors.systemGrey),
                    controller: _nameController,
                    hint: "Your Name",
                    width: double.infinity,
                  ),
                  const SizedBox(height: 20),

                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text("USERNAME", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: CupertinoColors.systemGrey)),
                  ),
                  _uiHelper.customTextFieldUsername(
                    icon: const Icon(Iconsax.link_1, color: CupertinoColors.systemGrey),
                    controller: _usernameController,
                    hint: "username",
                    width: double.infinity,
                  ),
                  const SizedBox(height: 20),

                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text("BIO", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: CupertinoColors.systemGrey)),
                  ),
                  _buildBioField(),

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
  void initState() {
    super.initState();
    _initializePermissionsAndSetup();
  }

  Future<void> _initializePermissionsAndSetup() async {
    await Permission.camera.request();
    final hasCamera = await Permission.camera.isGranted;

    if (hasCamera) {
      if (mounted) setState(() => _hasPermissions = true);
      await _initCamera();
    }
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras == null || _cameras!.isEmpty) return;

    // Default to front camera for avatars if available!
    _selectedCameraIndex = _cameras!.length > 1 ? 1 : 0;

    final controller = CameraController(
      _cameras![_selectedCameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      await controller.setFlashMode(_flashMode);

      if (mounted) {
        setState(() {
          _cameraController = controller;
        });
      }
    } catch (e) {
      debugPrint("Camera Init Error: $e");
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2 || _isFlipping) return;

    setState(() => _isFlipping = true);
    final oldController = _cameraController;
    _cameraController = null;
    await oldController?.dispose();
    await Future.delayed(const Duration(milliseconds: 400));

    _selectedCameraIndex = _selectedCameraIndex == 0 ? 1 : 0;

    final newController = CameraController(
      _cameras![_selectedCameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
    );

    await newController.initialize();
    try { await newController.setFlashMode(_flashMode); } catch (_) {}

    if (mounted) {
      setState(() {
        _cameraController = newController;
        _isFlipping = false;
      });
    }
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    FlashMode nextMode = _flashMode == FlashMode.off ? FlashMode.auto :
    (_flashMode == FlashMode.auto ? FlashMode.always : FlashMode.off);
    try {
      await _cameraController!.setFlashMode(nextMode);
      setState(() => _flashMode = nextMode);
    } catch (_) {}
  }

  Future<void> _takePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    try {
      final XFile photo = await _cameraController!.takePicture();
      File imageFile = File(photo.path);

      if (_selectedCameraIndex == 1) { // Flip front camera
        imageFile = await _flipImageHorizontally(imageFile);
      }

      // 🛠️ Return the captured file back to ProfileScreen for cropping
      if (mounted) Navigator.pop(context, imageFile);
    } catch (e) {
      debugPrint("Take Photo Error: $e");
    }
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
          padding: EdgeInsets.zero,
          onPressed: onTap,
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                height: 50, width: 50,
                color: active ? Colors.white : Colors.black26,
                child: Icon(icon, color: active ? Colors.black : Colors.white, size: 24),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPermissions) return const CupertinoPageScaffold(child: Center(child: Text("Camera permission required")));

    Widget baseCameraLayer = Container(color: Colors.black);
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      baseCameraLayer = SizedBox.expand(
        child: ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _cameraController!.value.previewSize?.height ?? 1,
              height: _cameraController!.value.previewSize?.width ?? 1,
              child: CameraPreview(_cameraController!),
            ),
          ),
        ),
      );
    }

    if (_isBeautyMode) {
      baseCameraLayer = Stack(
        fit: StackFit.expand,
        children: [
          baseCameraLayer,
          Opacity(
            opacity: 0.45,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  1.2, 0.0, 0.0, 0.0, 20.0,
                  0.0, 1.2, 0.0, 0.0, 20.0,
                  0.0, 0.0, 1.3, 0.0, 30.0,
                  0.0, 0.0, 0.0, 1.0, 0.0,
                ]),
                child: baseCameraLayer,
              ),
            ),
          ),
        ],
      );
    }

    baseCameraLayer = ColorFiltered(
      colorFilter: ColorFilter.matrix(_filters[_selectedFilterIndex]["matrix"]),
      child: baseCameraLayer,
    );

    return CupertinoPageScaffold(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          baseCameraLayer,

          if (_isFlipping)
            BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.black26)
            ),

          // Top Controls
          Positioned(
            top: 50, left: 20, right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 28)),
              ],
            ),
          ),

          // Sidebar Tools
          if (!_showFilters)
            Positioned(
              right: 15, top: 120,
              child: Column(
                children: [
                  _buildSidebarTool(Iconsax.magicpen_copy, "Filters", () => setState(() => _showFilters = true)),
                  _buildSidebarTool(Iconsax.star_1_copy, "Beauty", () => setState(() => _isBeautyMode = !_isBeautyMode), active: _isBeautyMode),
                ],
              ),
            ),

          // Bottom Controls
          if (!_showFilters)
            Positioned(
              bottom: 40, left: 30, right: 30,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(onTap: _switchCamera, child: const Icon(Iconsax.camera_copy, color: Colors.white, size: 32)),
                  GestureDetector(
                    onTap: _takePhoto,
                    child: Container(
                      height: 80, width: 80,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
                      child: Center(child: Container(height: 60, width: 60, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
                    ),
                  ),
                  GestureDetector(
                      onTap: _toggleFlash,
                      child: Icon(_flashMode == FlashMode.auto ? Icons.flash_auto : (_flashMode == FlashMode.always ? Icons.flash_on : Icons.flash_off), color: Colors.white, size: 32)
                  ),
                ],
              ),
            ),

          // Filter Tray
          if (_showFilters)
            Positioned(
              bottom: 40, left: 0, right: 0,
              child: Column(
                children: [
                  SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () => setState(() => _selectedFilterIndex = i),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          child: Column(
                            children: [
                              CircleAvatar(radius: 30, backgroundColor: _selectedFilterIndex == i ? Colors.white : Colors.white24, child: Text( _filters[i]["name"][0], style: const TextStyle(color: Colors.black))),
                              const SizedBox(height: 4),
                              Text(_filters[i]["name"], style: const TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  CupertinoButton(child: const Text("Done", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), onPressed: () => setState(() => _showFilters = false)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}