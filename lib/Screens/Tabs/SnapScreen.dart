import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:provider/provider.dart';

import '../../Provider/PostProvider.dart';
import '../../Provider/ThemeProvider.dart'; //  Added ThemeProvider

class SnapScreen extends StatefulWidget {
  const SnapScreen({super.key});

  @override
  State<SnapScreen> createState() => _SnapScreenState();
}

class _SnapScreenState extends State<SnapScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  int _selectedCameraIndex = 0;

  final DraggableScrollableController _sheetController = DraggableScrollableController();

  List<AssetEntity> _mediaList = [];
  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _selectedAlbum;

  bool _isCameraInitialized = false;
  bool _hasPermissions = false;
  bool _isCameraFullScreen = false;

  FlashMode _flashMode = FlashMode.off;
  bool _isFlipping = false;

  bool _showFilters = false;
  bool _showStickers = false;
  bool _isBeautyMode = false;
  int _selectedFilterIndex = 0;

  String? _selectedLiveSticker;
  Offset _stickerPosition = const Offset(150, 300);
  double _stickerScale = 1.0;
  bool _isDraggingSticker = false;
  bool _isHoveringTrash = false;
  final List<String> _availableStickers = ["🐶", "😎", "👑", "✨", "❤️", "🔥", "🎉", "👽", "🦋", "🌈"];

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
    await [Permission.camera, Permission.photos, Permission.storage].request();
    final hasCamera = await Permission.camera.isGranted;
    final hasPhotos = await Permission.photos.isGranted || await Permission.storage.isGranted;

    if (hasCamera && hasPhotos) {
      if (mounted) setState(() => _hasPermissions = true);
      await _initCamera();
      await _fetchGalleryFolders();
    } else {
      if (mounted) setState(() => _hasPermissions = false);
    }
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras == null || _cameras!.isEmpty) return;
    final controller = CameraController(_cameras![_selectedCameraIndex], ResolutionPreset.high, enableAudio: false);
    try {
      await controller.initialize();
      await controller.setFlashMode(_flashMode);
      if (mounted) setState(() { _cameraController = controller; _isCameraInitialized = true; });
    } catch (e) { debugPrint("Camera Init Error: $e"); }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2 || _isFlipping || _cameraController == null) return;
    try {
      setState(() => _isFlipping = true);
      final oldController = _cameraController;
      _cameraController = null;
      await oldController?.dispose();
      await Future.delayed(const Duration(milliseconds: 400));
      _selectedCameraIndex = _selectedCameraIndex == 0 ? 1 : 0;
      final newController = CameraController(_cameras![_selectedCameraIndex], ResolutionPreset.high, enableAudio: false);
      await newController.initialize();
      try { await newController.setFlashMode(_flashMode); } catch (_) {}
      if (mounted) setState(() { _cameraController = newController; });
    } catch (e) { debugPrint("Camera Switch Error: $e"); }
    finally { if (mounted) setState(() => _isFlipping = false); }
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    FlashMode nextMode;
    if (_flashMode == FlashMode.off) nextMode = FlashMode.auto;
    else if (_flashMode == FlashMode.auto) nextMode = FlashMode.always;
    else nextMode = FlashMode.off;
    try { await _cameraController!.setFlashMode(nextMode); setState(() => _flashMode = nextMode); } catch (_) {}
  }

  IconData _getFlashIcon() {
    if (_flashMode == FlashMode.auto) return Icons.flash_auto;
    if (_flashMode == FlashMode.always) return Icons.flash_on;
    return Icons.flash_off;
  }

  Future<void> _takePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      HapticFeedback.mediumImpact(); // Added Haptic Feedback
      final XFile photo = await _cameraController!.takePicture();
      File imageFile = File(photo.path);
      if (_selectedCameraIndex == 1) imageFile = await _flipImageHorizontally(imageFile);
      _goToPreview(imageFile, isTempFile: true);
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
    final flippedFile = File('${tempDir.path}/flipped.jpg');
    await flippedFile.writeAsBytes(flippedBytes!.buffer.asUint8List());
    return flippedFile;
  }

  Future<void> _fetchGalleryFolders() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (ps.isAuth || ps == PermissionState.limited) {
      final albums = await PhotoManager.getAssetPathList(type: RequestType.image, hasAll: true);
      if (albums.isNotEmpty) {
        setState(() { _albums = albums; _selectedAlbum = albums[0]; });
        _fetchMediaFromAlbum(_selectedAlbum!);
      }
    }
  }

  Future<void> _fetchMediaFromAlbum(AssetPathEntity album) async {
    final media = await album.getAssetListPaged(page: 0, size: 60);
    setState(() => _mediaList = media);
  }

  void _goToPreview(File file, {bool isTempFile = false}) {
    Navigator.push(context, CupertinoPageRoute(
      builder: (context) => PostPreviewScreen(
        imageFile: file,
        colorMatrix: _filters[_selectedFilterIndex]["matrix"],
        isBeautyMode: _isBeautyMode,
        isTempFile: isTempFile,
      ),
    ));
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _sheetController.dispose();
    super.dispose();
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
    //  Theme Injection
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor = CupertinoColors.label.resolveFrom(context);

    if (!_hasPermissions) return CupertinoPageScaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        child: const Center(child: Padding(
          padding: EdgeInsets.all(8.0),
          child: Text("Please grant Camera and Photos permission in Settings."),
        )));

    Widget baseCameraLayer;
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
    } else {
      baseCameraLayer = Container(color: Colors.black);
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
        backgroundColor: Colors.black, // Camera environment stays black for immersion
        child: Stack(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: _isCameraFullScreen ? MediaQuery.of(context).size.height : MediaQuery.of(context).size.height * 0.52,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(_isCameraFullScreen ? 0 : 2)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    baseCameraLayer,
                    if (_selectedLiveSticker != null)
                      Positioned(
                        left: _stickerPosition.dx,
                        top: _stickerPosition.dy,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onPanStart: (_) => setState(() => _isDraggingSticker = true),
                              onPanUpdate: (details) {
                                setState(() {
                                  _stickerPosition += details.delta;
                                  _isHoveringTrash = _stickerPosition.dy > MediaQuery.of(context).size.height - 200;
                                });
                              },
                              onPanEnd: (_) {
                                setState(() {
                                  _isDraggingSticker = false;
                                  if (_isHoveringTrash) _selectedLiveSticker = null;
                                  _isHoveringTrash = false;
                                });
                              },
                              child: Opacity(
                                opacity: _isHoveringTrash ? 0.4 : 1.0,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.white.withValues(alpha:0.6), width: 1.5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(_selectedLiveSticker!, style: TextStyle(fontSize: 60 * _stickerScale, height: 1.0)),
                                ),
                              ),
                            ),
                            Positioned(
                              top: -12, left: -12,
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedLiveSticker = null),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                                  child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 16),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: -12, right: -12,
                              child: GestureDetector(
                                onPanUpdate: (details) {
                                  setState(() { _stickerScale = (_stickerScale + (details.delta.dx + details.delta.dy) * 0.01).clamp(0.5, 4.0); });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: const Icon(Iconsax.maximize_4_copy, color: Colors.black, size: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_isFlipping)
                      BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(color: Colors.black26)),
                    if (_isDraggingSticker)
                      Positioned(
                        bottom: 80, left: 0, right: 0,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: _isHoveringTrash ? 70 : 50, width: _isHoveringTrash ? 70 : 50,
                            decoration: BoxDecoration(color: _isHoveringTrash ? Colors.red : Colors.black54, shape: BoxShape.circle),
                            child: Icon(CupertinoIcons.trash, color: Colors.white, size: _isHoveringTrash ? 32 : 24),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 50, left: 20, right: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (!_isCameraFullScreen)
                            GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 28)),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => setState(() => _isCameraFullScreen = !_isCameraFullScreen),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                              child: Icon(_isCameraFullScreen ? Iconsax.arrow_down_1_copy : Iconsax.maximize_copy, color: Colors.white, size: 22),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isCameraFullScreen && !_showFilters && !_showStickers && !_isDraggingSticker)
                      Positioned(
                        right: 15, top: 120,
                        child: Column(
                          children: [
                            _buildSidebarTool(Iconsax.magicpen_copy, "Filters", () => setState(() => _showFilters = true)),
                            _buildSidebarTool(Iconsax.emoji_happy_copy, "Stickers", () => setState(() => _showStickers = true)),
                            _buildSidebarTool(Iconsax.star_1_copy, "Beauty", () => setState(() => _isBeautyMode = !_isBeautyMode), active: _isBeautyMode),
                          ],
                        ),
                      ),
                    if (!_showFilters && !_showStickers && !_isDraggingSticker)
                      Positioned(
                        bottom: 30, left: 30, right: 30,
                        child: Row(
                          mainAxisAlignment: _isCameraFullScreen ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                          children: [
                            if(_isCameraFullScreen)
                              GestureDetector(onTap: _switchCamera, child: const Icon(Iconsax.camera_copy, color: Colors.white, size: 32)),
                            GestureDetector(
                              onTap: _takePhoto,
                              child: Container(
                                height: 80, width: 80,
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
                                child: Center(child: Container(height: 60, width: 60, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
                              ),
                            ),
                            if(_isCameraFullScreen)
                              GestureDetector(onTap: _toggleFlash, child: Icon(_getFlashIcon(), color: Colors.white, size: 32)),
                          ],
                        ),
                      ),
                    if (_showFilters) Positioned(bottom: 40, left: 0, right: 0, child: _buildFilterTray()),
                    if (_showStickers) Positioned(bottom: 40, left: 0, right: 0, child: _buildStickerTray()),
                  ],
                ),
              ),
            ),
            if (!_isCameraFullScreen)
              DraggableScrollableSheet(
                controller: _sheetController,
                initialChildSize: 0.48,
                minChildSize: 0.48,
                maxChildSize: 0.95,
                builder: (BuildContext context, ScrollController scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor, //  Themed Gallery Background
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(1)),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onVerticalDragUpdate: (details) {
                              double newSize = _sheetController.size - (details.delta.dy / MediaQuery.of(context).size.height);
                              _sheetController.jumpTo(newSize.clamp(0.48, 0.95));
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<AssetPathEntity>(
                                        value: _selectedAlbum,
                                        focusColor: Colors.transparent,
                                        dropdownColor: theme.scaffoldBackgroundColor, //  Themed dropdown
                                        borderRadius: BorderRadius.circular(16),
                                        elevation: 4,
                                        icon: Padding(
                                          padding: const EdgeInsets.only(left: 8.0),
                                          child: Icon(CupertinoIcons.chevron_down, size: 16, color: textColor),
                                        ),
                                        isExpanded: true,
                                        items: _albums.map((album) {
                                          return DropdownMenuItem(
                                            value: album,
                                            child: Text(
                                              album.name,
                                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: textColor),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (AssetPathEntity? newAlbum) {
                                          if (newAlbum != null) {
                                            setState(() => _selectedAlbum = newAlbum);
                                            _fetchMediaFromAlbum(newAlbum);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Container(
                                    width: 40, height: 5,
                                    decoration: BoxDecoration(
                                      color: themeProvider.currentThemeType == ThemeModeType.custom ? themeProvider.customDividerColor : CupertinoColors.systemGrey4.resolveFrom(context),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: _mediaList.isEmpty
                                ? const Center(child: CupertinoActivityIndicator())
                                : GridView.builder(
                              controller: scrollController,
                              physics: const BouncingScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4, crossAxisSpacing: 2, mainAxisSpacing: 2,
                              ),
                              itemCount: _mediaList.length,
                              itemBuilder: (context, index) {
                                return GestureDetector(
                                  onTap: () async {
                                    File? file = await _mediaList[index].file;
                                    if (file != null) _goToPreview(file);
                                  },
                                  child: AssetThumbnail(asset: _mediaList[index]),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        )
    );
  }

  Widget _buildFilterTray() {
    return Column(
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
    );
  }

  Widget _buildStickerTray() {
    return Column(
      children: [
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _availableStickers.length,
            itemBuilder: (context, i) => GestureDetector(
              onTap: () => setState(() {
                _selectedLiveSticker = _availableStickers[i];
                _showStickers = false;
                _stickerScale = 1.0;
                _stickerPosition = Offset(MediaQuery.of(context).size.width / 2 - 30, MediaQuery.of(context).size.height / 3);
              }),
              child: Padding(padding: const EdgeInsets.all(8.0), child: Text(_availableStickers[i], style: const TextStyle(fontSize: 40))),
            ),
          ),
        ),
        CupertinoButton(child: const Text("Cancel", style: TextStyle(color: Colors.white)), onPressed: () => setState(() => _showStickers = false)),
      ],
    );
  }
}

class AssetThumbnail extends StatelessWidget {
  final AssetEntity asset;
  const AssetThumbnail({super.key, required this.asset});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: asset.thumbnailData,
      builder: (_, snap) => snap.hasData ? Image.memory(snap.data!, fit: BoxFit.cover) : Container(color: CupertinoColors.systemFill.resolveFrom(context)),
    );
  }
}

class PostPreviewScreen extends StatefulWidget {
  final File imageFile;
  final List<double> colorMatrix;
  final bool isBeautyMode;

  final bool isTempFile;

  const PostPreviewScreen({super.key, this.isBeautyMode = false, required this.imageFile, required this.colorMatrix, this.isTempFile = false});
  @override
  State<PostPreviewScreen> createState() => _PostPreviewScreenState();
}

class _PostPreviewScreenState extends State<PostPreviewScreen> {
  late File _currentImage;
  final TextEditingController _captionController = TextEditingController();
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _currentImage = widget.imageFile;
  }

  final List<File> _tempFiles = [];

  @override
  void dispose() {
    _captionController.dispose();
    if (widget.isTempFile && widget.imageFile.existsSync()) {
      try { widget.imageFile.deleteSync(); } catch (_) {}
    }
    for (var f in _tempFiles) {
      if (f.existsSync()) {
        try { f.deleteSync(); } catch (_) {}
      }
    }
    super.dispose();
  }

  void _openEditor() async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (context) => ProImageEditor.file(_currentImage, callbacks: ProImageEditorCallbacks(
        onImageEditingComplete: (Uint8List bytes) async {
          final tempDir = Directory.systemTemp;
          final editedFile = await File('${tempDir.path}/edited_snap_${DateTime.now().millisecondsSinceEpoch}.jpg').writeAsBytes(bytes);
          _tempFiles.add(editedFile);
          if (mounted) setState(() => _currentImage = editedFile);
          if (context.mounted) Navigator.pop(context);
        },
      )),
    ));
  }

  Future<void> _shareSnap() async {
    if (_isUploading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isUploading = true);
    final provider = Provider.of<PostProvider>(context, listen: false);
    final errorMessage = await provider.uploadSnap(_currentImage, _captionController.text.trim());
    if (mounted) {
      setState(() => _isUploading = false);
      if (errorMessage == null) {
        Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
      }
      else {
        showCupertinoDialog(context: context, builder: (context) => CupertinoAlertDialog(
          title: const Text("Oops!"), content: Text(errorMessage),
          actions: [CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(context), child: const Text("OK"))],
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    //  Theme Resolution
    final theme = CupertinoTheme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor = CupertinoColors.label.resolveFrom(context);
    final iconColor = themeProvider.currentThemeType == ThemeModeType.custom ? themeProvider.customIconColor : theme.primaryColor;

    Widget previewImage = Image.file(_currentImage, fit: BoxFit.cover, width: double.infinity);
    if (widget.isBeautyMode) {
      previewImage = Stack(fit: StackFit.expand, children: [
        previewImage,
        Opacity(opacity: 0.45, child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
          child: ColorFiltered(colorFilter: const ColorFilter.matrix(<double>[1.2,0.0,0.0,0.0,20.0,0.0,1.2,0.0,0.0,20.0,0.0,0.0,1.3,0.0,30.0,0.0,0.0,0.0,1.0,0.0]),
            child: Image.file(_currentImage, fit: BoxFit.cover, width: double.infinity),
          ),
        ),
        ),
      ]);
    }
    previewImage = ColorFiltered(colorFilter: ColorFilter.matrix(widget.colorMatrix), child: previewImage);

    return Stack(
      children: [
        CupertinoPageScaffold(
          backgroundColor: theme.scaffoldBackgroundColor, //  Themed Matte Background
          navigationBar: CupertinoNavigationBar(
            middle: Text("New Snap", style: TextStyle(color: textColor)),
            backgroundColor: theme.scaffoldBackgroundColor,
            border: null,
          ),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(child: previewImage),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: CupertinoTextField(
                    controller: _captionController,
                    placeholder: "Write a caption for your Snap...",
                    style: TextStyle(color: textColor),
                    placeholderStyle: TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context)),
                    maxLines: 3, minLines: 1, maxLength: 500,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemFill.resolveFrom(context), //  Adaptive Input BG
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Container(
                  height: 60, padding: const EdgeInsets.symmetric(horizontal: 20), margin: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _openEditor,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Iconsax.magicpen_copy, size: 28, color: iconColor), //  Themed Icon
                            const SizedBox(height: 4),
                            Text("Edit", style: TextStyle(fontSize: 12, color: textColor)),
                          ],
                        ),
                      ),
                      const Spacer(),
                      CupertinoButton.filled(
                        borderRadius: BorderRadius.circular(30),
                        onPressed: _isUploading ? null : _shareSnap,
                        child: const Text("Share Snap", style: TextStyle(fontWeight: FontWeight.w600)),
                      )
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
        if (_isUploading)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoActivityIndicator(radius: 20, color: Colors.white),
                  SizedBox(height: 16),
                  Text("Sharing Snap...", style: TextStyle(color: Colors.white, fontSize: 16, decoration: TextDecoration.none)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}