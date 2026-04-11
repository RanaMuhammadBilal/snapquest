import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

class SnapScreen extends StatefulWidget {
  const SnapScreen({super.key});

  @override
  State<SnapScreen> createState() => _SnapScreenState();
}

class _SnapScreenState extends State<SnapScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;

  // 🛠️ 1. Added a Controller to manually command the sheet
  final DraggableScrollableController _sheetController = DraggableScrollableController();

  // Gallery State
  List<AssetEntity> _mediaList = [];
  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _selectedAlbum;

  bool _isCameraInitialized = false;
  bool _hasPermissions = false;
  bool _isCameraFullScreen = false;

  @override
  void initState() {
    super.initState();
    _initializePermissionsAndSetup();
  }

  Future<void> _initializePermissionsAndSetup() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.photos,
      Permission.storage,
    ].request();

    if (statuses[Permission.camera]!.isGranted || statuses[Permission.photos]!.isGranted) {
      setState(() => _hasPermissions = true);
      _initCamera();
      _fetchGalleryFolders();
    }
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      _cameraController = CameraController(
        _cameras![0],
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (mounted) setState(() => _isCameraInitialized = true);
    }
  }

  Future<void> _takePhoto() async {
    if (!_cameraController!.value.isInitialized) return;

    final XFile photo = await _cameraController!.takePicture();
    _goToPreview(File(photo.path));
  }

  Future<void> _fetchGalleryFolders() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (ps.isAuth) {
      List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(type: RequestType.image);
      if (albums.isNotEmpty) {
        setState(() {
          _albums = albums;
          _selectedAlbum = albums[0];
        });
        _fetchMediaFromAlbum(_selectedAlbum!);
      }
    }
  }

  Future<void> _fetchMediaFromAlbum(AssetPathEntity album) async {
    List<AssetEntity> media = await album.getAssetListPaged(page: 0, size: 60);
    setState(() => _mediaList = media);
  }

  void _goToPreview(File file) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => PostPreviewScreen(imageFile: file),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _sheetController.dispose(); // 🛠️ Always dispose your controllers!
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPermissions) {
      return const CupertinoPageScaffold(
        child: Center(child: Text("Permissions required for Camera & Gallery")),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.black,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // 1. TOP HALF: CAMERA PREVIEW
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: _isCameraFullScreen
                  ? MediaQuery.of(context).size.height
                  : MediaQuery.of(context).size.height * 0.5,
              width: double.infinity,
              child: _isCameraInitialized
                  ? Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(_cameraController!),
                  if (!_isCameraFullScreen)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            CupertinoIcons.xmark, // Native iOS close icon
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),

                  Positioned(
                    top: 16,
                    right: 16,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() => _isCameraFullScreen = !_isCameraFullScreen),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          _isCameraFullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: GestureDetector(
                        onTap: _takePhoto,
                        child: Container(
                          height: 70,
                          width: 70,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            color: Colors.white.withAlpha(77),
                          ),
                        ),
                      ),
                    ),
                  )
                ],
              )
                  : const Center(child: CupertinoActivityIndicator(color: Colors.white)),
            ),

            // 2. BOTTOM HALF: DRAGGABLE GALLERY
            if (!_isCameraFullScreen)
              DraggableScrollableSheet(
                controller: _sheetController, // 🛠️ Attached the new controller here
                initialChildSize: 0.48,
                minChildSize: 0.48,
                maxChildSize: 0.95,
                builder: (BuildContext context, ScrollController scrollController) {
                  return Container(
                    decoration: const BoxDecoration(
                      color: CupertinoColors.systemBackground,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      // 🛠️ Changed back to Column so the header NEVER stretches!
                      child: Column(
                        children: [
                          // --- THE STATIC DRAGGABLE HEADER ---
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onVerticalDragUpdate: (details) {
                              // 🛠️ Manually moves the sheet when the header is dragged
                              double newSize = _sheetController.size - (details.delta.dy / MediaQuery.of(context).size.height);
                              _sheetController.jumpTo(newSize.clamp(0.48, 0.95));
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // --- THE NEW MODERN DROPDOWN ---
                                  Expanded(
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<AssetPathEntity>(
                                        value: _selectedAlbum,
                                        focusColor: Colors.transparent,   // ← Removes focus splash

                                        dropdownColor: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        elevation: 4,
                                        icon: const Padding(
                                          padding: EdgeInsets.only(left: 8.0),
                                          child: Icon(CupertinoIcons.chevron_down, size: 16, color: Colors.black87),
                                        ),
                                        isExpanded: true,
                                        items: _albums.map((album) {
                                          return DropdownMenuItem(
                                            value: album,
                                            child: Text(
                                              album.name,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                  color: Colors.black87
                                              ),
                                              overflow: TextOverflow.ellipsis,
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

                                  // Little drag handle indicator
                                  Container(
                                    width: 40,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: CupertinoColors.systemGrey4,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // --- THE SCROLLABLE GRID ---
                          Expanded(
                            child: _mediaList.isEmpty
                                ? const Center(child: CupertinoActivityIndicator())
                                : GridView.builder(
                              controller: scrollController, // Grid handles its own bounce and sheet dragging
                              physics: const BouncingScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 2,
                                mainAxisSpacing: 2,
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
        ),
      ),
    );
  }
}

// Helper Widget to load Thumbnails super fast
class AssetThumbnail extends StatelessWidget {
  final AssetEntity asset;
  const AssetThumbnail({super.key, required this.asset});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<int>?>(
      future: asset.thumbnailDataWithSize(const ThumbnailSize(200, 200)),
      builder: (_, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && snapshot.data != null) {
          return Image.memory(
            Uint8List.fromList(snapshot.data!),
            fit: BoxFit.cover,
          );
        }
        return Container(color: CupertinoColors.systemGrey5);
      },
    );
  }
}

// --- POST PREVIEW SCREEN ---
class PostPreviewScreen extends StatefulWidget {
  final File imageFile;
  const PostPreviewScreen({super.key, required this.imageFile});

  @override
  State<PostPreviewScreen> createState() => _PostPreviewScreenState();
}

class _PostPreviewScreenState extends State<PostPreviewScreen> {
  late File _currentImage;

  @override
  void initState() {
    super.initState();
    _currentImage = widget.imageFile;
  }

  void _openEditor() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProImageEditor.file(
          _currentImage,
          callbacks: ProImageEditorCallbacks(
            onImageEditingComplete: (Uint8List bytes) async {
              final tempDir = Directory.systemTemp;
              final editedFile = await File('${tempDir.path}/edited_snap.jpg').writeAsBytes(bytes);
              setState(() => _currentImage = editedFile);
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        middle: const Text("New Snap"),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text("Post", style: TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () {
            // TODO: Upload _currentImage to Supabase
            print("Uploading to Supabase...");
          },
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Image.file(_currentImage, fit: BoxFit.cover, width: double.infinity),
            ),

            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: CupertinoColors.systemGrey4, width: 0.5)),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _openEditor,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Iconsax.magicpen_copy, size: 28),
                        SizedBox(height: 4),
                        Text("Edit", style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),

                  const Spacer(),

                  CupertinoButton.filled(
                    borderRadius: BorderRadius.circular(30),
                    child: const Text("Share Snap", style: TextStyle(fontWeight: FontWeight.w600)),
                    onPressed: () {
                      // TODO: Upload logic
                    },
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}