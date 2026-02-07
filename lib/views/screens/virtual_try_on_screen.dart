import 'dart:async';
// no-op imports removed

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
// import removed

import '../../constants/app_colors.dart';
import '../../models/clothing_item.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../../widgets/ar_clothing_widget.dart';
import '../../widgets/add_clothing_dialog.dart';
import '../../widgets/dress_3d_widget.dart';

class PosePainter extends CustomPainter {
  final Pose pose;
  final Size canvasSize;
  
  PosePainter(this.pose, this.canvasSize);
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green.withValues(alpha: 0.6)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.fill;
    
    final linePaint = Paint()
      ..color = Colors.green.withValues(alpha: 0.8)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    
    // Draw key landmarks
    final keyLandmarks = [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
    ];
    
    for (final landmarkType in keyLandmarks) {
      final landmark = pose.landmarks[landmarkType];
      if (landmark != null) {
        canvas.drawCircle(
          Offset(landmark.x, landmark.y),
          4.0,
          paint,
        );
      }
    }
    
    // Draw shoulder line
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    if (leftShoulder != null && rightShoulder != null) {
      canvas.drawLine(
        Offset(leftShoulder.x, leftShoulder.y),
        Offset(rightShoulder.x, rightShoulder.y),
        linePaint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class VirtualTryOnScreen extends StatefulWidget {
  const VirtualTryOnScreen({super.key});

  @override
  State<VirtualTryOnScreen> createState() => _VirtualTryOnScreenState();
}

class _VirtualTryOnScreenState extends State<VirtualTryOnScreen> {
  CameraController? _cameraController;
  Future<void>? _initializeControllerFuture;
  String? _statusMessage;
  late final PoseDetector _poseDetector;
  bool _isProcessingImage = false;
  late final SelfieSegmenter _segmenter;
  bool _hasMask = false;

  // AR Overlay state
  ClothingItem? _selectedItem;
  Offset _overlayPosition = const Offset(0, 0);
  double _overlayScale = 1.0;
  double _overlayRotation = 0.0;
  
  // Pose tracking state
  Pose? _currentPose;
  bool _isPoseDetected = false;

  // Gesture helpers
  Offset _initialFocalPoint = Offset.zero;
  double _initialScale = 1.0;
  double _initialRotation = 0.0;
  Offset _initialPosition = Offset.zero;
  
  // AR settings
  bool _autoFitEnabled = true;
  bool _poseTrackingEnabled = true;
  bool _3dEffectsEnabled = true;

  @override
  void initState() {
    super.initState();
    _poseDetector = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
    _segmenter = SelfieSegmenter(
      mode: SegmenterMode.stream,
      enableRawSizeMask: true,
    );
    _initCamera();
  }

  Widget _buildMaskLayer() {
    // Placeholder for mask visualization
    // In a production app, you would process the segmentation mask here
    // to create proper background/foreground separation
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.1),
            ],
          ),
        ),
      ),
    );
  }

  InputImage _buildInputImageFromCameraImage(CameraImage image, CameraDescription cameraDescription) {
    final InputImageRotation rotation = _rotationFromDegrees(cameraDescription.sensorOrientation);
    final InputImageFormat format = InputImageFormat.yuv420;
    // Use the first plane bytes with bytesPerRow metadata; sufficient for pose on most devices
    final InputImageMetadata metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: format,
      bytesPerRow: image.planes.first.bytesPerRow,
    );
    return InputImage.fromBytes(bytes: image.planes.first.bytes, metadata: metadata);
  }

  InputImageRotation _rotationFromDegrees(int degrees) {
    switch (degrees) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      case 0:
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  Future<void> _initCamera() async {
    try {
      // Simulator check without using BuildContext (safe in initState)
      final deviceInfo = DeviceInfoPlugin();
      bool isSimulator = false;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await deviceInfo.iosInfo;
        isSimulator = !ios.isPhysicalDevice;
      }
      if (isSimulator) {
        setState(() {
          _cameraController = null;
          _initializeControllerFuture = Future.value();
          _statusMessage = 'Camera not available on simulator';
        });
        return;
      }
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        setState(() {
          _statusMessage = 'Camera permission denied';
          _initializeControllerFuture = Future.value();
        });
        return;
      }
      final List<CameraDescription> cameras = await availableCameras()
          .timeout(const Duration(seconds: 8), onTimeout: () => <CameraDescription>[]);
      if (cameras.isEmpty) {
        setState(() {
          _statusMessage = 'No camera found on this device';
          _initializeControllerFuture = Future.value();
        });
        return;
      }
      final CameraDescription camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      final init = controller
          .initialize()
          .timeout(const Duration(seconds: 8), onTimeout: () => Future.error('Camera initialization timeout'));
      setState(() {
        _cameraController = controller;
        _initializeControllerFuture = init;
        _statusMessage = null;
      });
      await init;
      await _cameraController?.startImageStream((CameraImage image) async {
        if (_isProcessingImage || _cameraController == null) return;
        _isProcessingImage = true;
        try {
          final inputImage = _buildInputImageFromCameraImage(image, camera);
          final List<Pose> poses = await _poseDetector.processImage(inputImage);
          final SegmentationMask? segMask = await _segmenter.processImage(inputImage);
          if (segMask != null) {
            // Store the mask for processing - the actual bytes will be processed in the mask layer
            // SegmentationMask provides width, height, and mask data through different methods
            if (!_hasMask) {
              setState(() {
                _hasMask = true;
              });
            }
          }
          if (poses.isNotEmpty && _poseTrackingEnabled) {
            final Pose pose = poses.first;
            _updatePoseTracking(pose, Size(image.width.toDouble(), image.height.toDouble()));
          }
        } catch (_) {
        } finally {
          _isProcessingImage = false;
        }
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Camera error: $e';
        _initializeControllerFuture = Future.value();
      });
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _poseDetector.close();
    _segmenter.close();
    super.dispose();
  }

  void _updatePoseTracking(Pose pose, Size imageSize) {
    final PoseLandmark? leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final PoseLandmark? rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final PoseLandmark? leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final PoseLandmark? rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    
    if (leftShoulder != null && rightShoulder != null) {
      final double shoulderMidX = (leftShoulder.x + rightShoulder.x) / 2;
      final double shoulderMidY = (leftShoulder.y + rightShoulder.y) / 2;
      final double shoulderDistance = (leftShoulder.x - rightShoulder.x).abs();
      
      // Calculate torso center
      double torsoY = shoulderMidY;
      if (leftHip != null && rightHip != null) {
        final double hipMidY = (leftHip.y + rightHip.y) / 2;
        torsoY = (shoulderMidY + hipMidY) / 2;
      }
      
      // Calculate clothing positioning based on garment type
      Offset clothingOffset = _calculateClothingOffset(_selectedItem?.category ?? 'tops', 
          shoulderMidX, shoulderMidY, torsoY);
      
      setState(() {
        _currentPose = pose;
        _isPoseDetected = true;
        
        if (_autoFitEnabled && _selectedItem != null) {
          // Auto-fit clothing to body
          _overlayPosition = Offset(
            clothingOffset.dx - imageSize.width / 2,
            clothingOffset.dy - imageSize.height / 2,
          );
          _overlayScale = _calculateClothingScale(_selectedItem!.category, shoulderDistance);
        }
      });
    }
  }
  
  Offset _calculateClothingOffset(String category, double shoulderX, double shoulderY, double torsoY) {
    switch (category) {
      case 'tops':
      case 'outerwear':
        return Offset(shoulderX, shoulderY + 20); // Slightly below shoulders
      case 'dresses':
        return Offset(shoulderX, shoulderY + 10); // Higher for dresses
      default:
        return Offset(shoulderX, torsoY);
    }
  }
  
  double _calculateClothingScale(String category, double shoulderWidth) {
    double baseScale = (shoulderWidth / 180).clamp(0.5, 2.0);
    
    switch (category) {
      case 'dresses':
        return baseScale * 1.2; // Dresses are typically wider
      case 'outerwear':
        return baseScale * 1.1; // Jackets are slightly larger
      case 'tops':
      default:
        return baseScale;
    }
  }

  void _onSelectItem(ClothingItem item) {
    setState(() {
      _selectedItem = item;
      if (!_autoFitEnabled) {
        _overlayScale = 1.0;
        _overlayRotation = 0.0;
        _overlayPosition = Offset.zero;
      }
    });
  }
  
  void _toggleAutoFit() {
    setState(() {
      _autoFitEnabled = !_autoFitEnabled;
    });
  }
  
  void _togglePoseTracking() {
    setState(() {
      _poseTrackingEnabled = !_poseTrackingEnabled;
    });
  }
  
  void _toggle3DEffects() {
    setState(() {
      _3dEffectsEnabled = !_3dEffectsEnabled;
    });
  }
  
  void _showAddClothingDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AddClothingDialog(
          onClothingAdded: (ClothingItem newItem) {
            setState(() {
              sampleWardrobe.add(newItem);
              _selectedItem = newItem;
            });
          },
        );
      },
    );
  }
  
  void _resetClothingPosition() {
    setState(() {
      _overlayPosition = Offset.zero;
      _overlayScale = 1.0;
      _overlayRotation = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Virtual Try-On'),
        backgroundColor: AppColors.darkBackground,
      ),
      bottomNavigationBar: const CustomBottomNavigationBar(),
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<void>(
              future: _initializeControllerFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Center(
                    child: _statusMessage != null
                        ? Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              _statusMessage!,
                              style: const TextStyle(color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : const CircularProgressIndicator(),
                  );
                }
                if (_cameraController == null || !_cameraController!.value.isInitialized) {
                  return Center(
                    child: Text(
                      _statusMessage ?? 'Camera not available',
                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(_cameraController!),
                        if (_hasMask) Positioned.fill(child: _buildMaskLayer()),
                        if (_selectedItem != null) _buildAROverlay(constraints),
                        _buildARControls(),
                        if (_isPoseDetected) _buildPoseIndicators(constraints),
                        _buildStatusIndicator(),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          _buildWardrobeBar(),
        ],
      ),
    );
  }

  Widget _buildAROverlay(BoxConstraints constraints) {
    final center = Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
    final position = center + _overlayPosition;

    return Positioned.fill(
      child: GestureDetector(
        onScaleStart: (details) {
          // Always allow gesture interaction, but disable auto-fit when user starts interacting
          if (_autoFitEnabled) {
            setState(() {
              _autoFitEnabled = false;
            });
          }
          _initialFocalPoint = details.focalPoint;
          _initialScale = _overlayScale;
          _initialRotation = _overlayRotation;
          _initialPosition = _overlayPosition;
        },
        onScaleUpdate: (details) {
          setState(() {
            _overlayScale = (_initialScale * details.scale).clamp(0.2, 4.0);
            _overlayRotation = _initialRotation + details.rotation;
            final delta = details.focalPoint - _initialFocalPoint;
            _overlayPosition = _initialPosition + delta;
          });
        },
        onTap: () {
          // Double tap to reset position
        },
        child: Transform.translate(
          offset: position - center,
          child: Transform.rotate(
            angle: _overlayRotation,
            child: Transform.scale(
              scale: _overlayScale,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _selectedItem!.category == 'dresses' && _3dEffectsEnabled
                      ? Dress3DWidget(
                          item: _selectedItem!,
                          width: 200,
                          height: 250,
                          customColor: _selectedItem!.customColor,
                        )
                      : ARClothingWidget(
                          item: _selectedItem!,
                          width: 200,
                          height: 250,
                          customColor: _selectedItem!.customColor,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  

  
  Widget _buildARControls() {
    return Positioned(
      top: 60,
      right: 16,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                IconButton(
                  onPressed: _toggleAutoFit,
                  icon: Icon(
                    _autoFitEnabled ? Icons.auto_fix_high : Icons.auto_fix_off,
                    color: _autoFitEnabled ? Colors.green : Colors.white,
                  ),
                  tooltip: 'Auto-fit clothing',
                ),
                IconButton(
                  onPressed: _togglePoseTracking,
                  icon: Icon(
                    _poseTrackingEnabled ? Icons.accessibility : Icons.accessibility_new,
                    color: _poseTrackingEnabled ? Colors.green : Colors.white,
                  ),
                  tooltip: 'Pose tracking',
                ),
                IconButton(
                  onPressed: _toggle3DEffects,
                  icon: Icon(
                    _3dEffectsEnabled ? Icons.view_in_ar : Icons.view_in_ar_outlined,
                    color: _3dEffectsEnabled ? Colors.green : Colors.white,
                  ),
                  tooltip: '3D Effects',
                ),
                IconButton(
                  onPressed: _showAddClothingDialog,
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.white,
                  ),
                  tooltip: 'Add custom clothing',
                ),
                if (_selectedItem != null)
                  IconButton(
                    onPressed: _resetClothingPosition,
                    icon: const Icon(
                      Icons.refresh,
                      color: Colors.white,
                    ),
                    tooltip: 'Reset position',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPoseIndicators(BoxConstraints constraints) {
    if (_currentPose == null) return const SizedBox.shrink();
    
    return Positioned.fill(
      child: CustomPaint(
        painter: PosePainter(_currentPose!, constraints.biggest),
      ),
    );
  }
  
  Widget _buildStatusIndicator() {
    return Positioned(
      top: 60,
      left: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _autoFitEnabled ? Icons.auto_mode : Icons.pan_tool,
              color: _autoFitEnabled ? Colors.green : Colors.orange,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              _autoFitEnabled ? 'Auto-fit' : 'Manual',
              style: TextStyle(
                color: _autoFitEnabled ? Colors.green : Colors.orange,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWardrobeBar() {
    return Container(
      height: 120,
      decoration: const BoxDecoration(
        color: AppColors.darkBackground,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        itemBuilder: (context, index) {
          // Add button as the last item
          if (index == sampleWardrobe.length) {
            return GestureDetector(
              onTap: _showAddClothingDialog,
              child: Container(
                width: 96,
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary,
                    style: BorderStyle.solid,
                    width: 2,
                  ),
                ),
                padding: const EdgeInsets.all(8),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primary,
                      size: 40,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add Custom',
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.primary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }
          
          final item = sampleWardrobe[index];
          final isSelected = _selectedItem?.id == item.id;
          return GestureDetector(
            onTap: () => _onSelectItem(item),
            child: Container(
              width: 96,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.cardBorder,
                ),
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: ARClothingWidget(
                      item: item,
                      width: 80,
                      height: 80,
                      customColor: item.customColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemCount: sampleWardrobe.length + 1, // +1 for the add button
      ),
    );
  }
}


