import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../services/threejs_virtual_tryon_service.dart';
import '../models/clothing_item.dart';

/// Widget that displays 3D virtual try-on using Three.js and WebView
class ThreeJSVirtualTryOnWidget extends StatefulWidget {
  final ClothingItem? selectedItem;
  final Pose? currentPose;
  final Function(String)? onStatusChange;
  final double width;
  final double height;
  
  const ThreeJSVirtualTryOnWidget({
    super.key,
    this.selectedItem,
    this.currentPose,
    this.onStatusChange,
    this.width = 400,
    this.height = 600,
  });

  @override
  State<ThreeJSVirtualTryOnWidget> createState() => _ThreeJSVirtualTryOnWidgetState();
}

class _ThreeJSVirtualTryOnWidgetState extends State<ThreeJSVirtualTryOnWidget> {
  late WebViewController _webViewController;
  late ThreeJSVirtualTryOnService _threeJSService;
  bool _isLoading = true;
  String _status = 'Initializing 3D Scene...';
  
  @override
  void initState() {
    super.initState();
    _threeJSService = ThreeJSVirtualTryOnService();
    _initializeWebView();
  }
  
  void _initializeWebView() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _status = 'Loading 3D Environment...';
            });
          },
          onPageFinished: (String url) async {
            await _initializeThreeJS();
          },
          onWebResourceError: (WebResourceError error) {
            setState(() {
              _status = 'Error loading 3D scene: ${error.description}';
              _isLoading = false;
            });
          },
        ),
      )
      ..loadHtmlString(_getThreeJSHTML());
  }
  
  Future<void> _initializeThreeJS() async {
    try {
      await _threeJSService.initialize(_webViewController);
      
      setState(() {
        _isLoading = false;
        _status = '3D Virtual Try-On Ready';
      });
      
      widget.onStatusChange?.call(_status);
      
      // Apply current clothing if available
      if (widget.selectedItem != null) {
        await _updateClothing();
      }
      
      // Apply current pose if available
      if (widget.currentPose != null) {
        await _threeJSService.updatePose(widget.currentPose!);
      }
      
    } catch (e) {
      setState(() {
        _isLoading = false;
        _status = 'Failed to initialize 3D scene: $e';
      });
    }
  }
  
  String _getThreeJSHTML() {
    return '''
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>3D Virtual Try-On</title>
        <style>
            body {
                margin: 0;
                padding: 0;
                overflow: hidden;
                background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                font-family: Arial, sans-serif;
            }
            
            #loading {
                position: absolute;
                top: 50%;
                left: 50%;
                transform: translate(-50%, -50%);
                color: white;
                text-align: center;
                z-index: 1000;
            }
            
            .spinner {
                border: 4px solid rgba(255, 255, 255, 0.3);
                border-radius: 50%;
                border-top: 4px solid white;
                width: 40px;
                height: 40px;
                animation: spin 1s linear infinite;
                margin: 0 auto 20px;
            }
            
            @keyframes spin {
                0% { transform: rotate(0deg); }
                100% { transform: rotate(360deg); }
            }
            
            #info {
                position: absolute;
                top: 10px;
                left: 10px;
                color: white;
                background: rgba(0, 0, 0, 0.5);
                padding: 10px;
                border-radius: 5px;
                font-size: 12px;
                z-index: 100;
            }
        </style>
    </head>
    <body>
        <div id="loading">
            <div class="spinner"></div>
            <div>Loading 3D Virtual Try-On...</div>
        </div>
        
        <div id="info">
            <div>🎮 Click and drag to rotate</div>
            <div>🔍 Scroll to zoom</div>
            <div>👕 Clothing will appear here</div>
        </div>
        
        <script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>
        <script src="https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/controls/OrbitControls.js"></script>
        
        <script>
            // Global variables
            let scene, camera, renderer, model, clothingMesh, controls;
            let currentClothing = null;
            let autoRotationEnabled = true;
            
            // Initialize Three.js scene
            function initVirtualTryOn() {
                // Hide loading screen
                document.getElementById('loading').style.display = 'none';
                
                // Scene setup
                scene = new THREE.Scene();
                scene.background = new THREE.Color(0x222222);
                
                // Camera setup
                camera = new THREE.PerspectiveCamera(75, window.innerWidth / window.innerHeight, 0.1, 1000);
                camera.position.set(0, 1.6, 3);
                
                // Renderer setup
                renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
                renderer.setSize(window.innerWidth, window.innerHeight);
                renderer.shadowMap.enabled = true;
                renderer.shadowMap.type = THREE.PCFSoftShadowMap;
                renderer.outputEncoding = THREE.sRGBEncoding;
                renderer.toneMapping = THREE.ACESFilmicToneMapping;
                renderer.toneMappingExposure = 1.0;
                
                document.body.appendChild(renderer.domElement);
                
                // Controls
                controls = new THREE.OrbitControls(camera, renderer.domElement);
                controls.enableDamping = true;
                controls.dampingFactor = 0.05;
                controls.target.set(0, 1, 0);
                
                // Lighting
                const ambientLight = new THREE.AmbientLight(0xffffff, 0.4);
                scene.add(ambientLight);
                
                const directionalLight = new THREE.DirectionalLight(0xffffff, 1.0);
                directionalLight.position.set(5, 10, 5);
                directionalLight.castShadow = true;
                directionalLight.shadow.mapSize.width = 2048;
                directionalLight.shadow.mapSize.height = 2048;
                scene.add(directionalLight);
                
                const fillLight = new THREE.DirectionalLight(0x4169E1, 0.3);
                fillLight.position.set(-5, 5, -5);
                scene.add(fillLight);
                
                // Ground
                const groundGeometry = new THREE.PlaneGeometry(10, 10);
                const groundMaterial = new THREE.MeshLambertMaterial({ 
                    color: 0x333333,
                    transparent: true,
                    opacity: 0.5
                });
                const ground = new THREE.Mesh(groundGeometry, groundMaterial);
                ground.rotation.x = -Math.PI / 2;
                ground.receiveShadow = true;
                scene.add(ground);
                
                // Load 3D human model
                loadHumanModel();
                
                // Event listeners
                window.addEventListener('resize', onWindowResize);
                
                // Start render loop
                animate();
                
                console.log('3D Virtual Try-On initialized successfully');
            }
            
            function loadHumanModel() {
                const humanGroup = new THREE.Group();
                
                // Head
                const headGeometry = new THREE.SphereGeometry(0.15, 16, 16);
                const headMaterial = new THREE.MeshLambertMaterial({ color: 0xffdbac });
                const head = new THREE.Mesh(headGeometry, headMaterial);
                head.position.y = 1.7;
                head.castShadow = true;
                humanGroup.add(head);
                
                // Neck
                const neckGeometry = new THREE.CylinderGeometry(0.08, 0.1, 0.2, 8);
                const neckMaterial = new THREE.MeshLambertMaterial({ color: 0xffdbac });
                const neck = new THREE.Mesh(neckGeometry, neckMaterial);
                neck.position.y = 1.5;
                neck.castShadow = true;
                humanGroup.add(neck);
                
                // Torso
                const torsoGeometry = new THREE.CylinderGeometry(0.2, 0.25, 0.8, 12);
                const torsoMaterial = new THREE.MeshLambertMaterial({ color: 0xffdbac });
                const torso = new THREE.Mesh(torsoGeometry, torsoMaterial);
                torso.position.y = 1.0;
                torso.castShadow = true;
                humanGroup.add(torso);
                
                // Arms
                const armGeometry = new THREE.CylinderGeometry(0.05, 0.08, 0.6, 8);
                const armMaterial = new THREE.MeshLambertMaterial({ color: 0xffdbac });
                
                const leftArm = new THREE.Mesh(armGeometry, armMaterial);
                leftArm.position.set(-0.35, 1.0, 0);
                leftArm.rotation.z = 0.2;
                leftArm.castShadow = true;
                humanGroup.add(leftArm);
                
                const rightArm = new THREE.Mesh(armGeometry, armMaterial);
                rightArm.position.set(0.35, 1.0, 0);
                rightArm.rotation.z = -0.2;
                rightArm.castShadow = true;
                humanGroup.add(rightArm);
                
                // Legs
                const legGeometry = new THREE.CylinderGeometry(0.08, 0.1, 0.8, 8);
                const legMaterial = new THREE.MeshLambertMaterial({ color: 0xffdbac });
                
                const leftLeg = new THREE.Mesh(legGeometry, legMaterial);
                leftLeg.position.set(-0.15, 0.2, 0);
                leftLeg.castShadow = true;
                humanGroup.add(leftLeg);
                
                const rightLeg = new THREE.Mesh(legGeometry, legMaterial);
                rightLeg.position.set(0.15, 0.2, 0);
                rightLeg.castShadow = true;
                humanGroup.add(rightLeg);
                
                model = humanGroup;
                scene.add(model);
            }
            
            function createClothing(type, color = 0x4169E1) {
                let clothingGeometry, clothingMaterial, clothing;
                
                switch(type) {
                    case 'tshirt':
                    case 'tops':
                        clothingGeometry = new THREE.CylinderGeometry(0.22, 0.27, 0.6, 12);
                        clothingMaterial = new THREE.MeshPhongMaterial({ 
                            color: color,
                            transparent: true,
                            opacity: 0.9,
                            shininess: 30
                        });
                        clothing = new THREE.Mesh(clothingGeometry, clothingMaterial);
                        clothing.position.y = 1.1;
                        break;
                        
                    case 'dress':
                    case 'dresses':
                        clothingGeometry = new THREE.CylinderGeometry(0.22, 0.45, 1.4, 12);
                        clothingMaterial = new THREE.MeshPhongMaterial({ 
                            color: color,
                            transparent: true,
                            opacity: 0.9,
                            shininess: 50
                        });
                        clothing = new THREE.Mesh(clothingGeometry, clothingMaterial);
                        clothing.position.y = 0.7;
                        break;
                        
                    case 'jacket':
                    case 'outerwear':
                        clothingGeometry = new THREE.CylinderGeometry(0.25, 0.3, 0.7, 12);
                        clothingMaterial = new THREE.MeshPhongMaterial({ 
                            color: color,
                            transparent: true,
                            opacity: 0.85,
                            shininess: 20
                        });
                        clothing = new THREE.Mesh(clothingGeometry, clothingMaterial);
                        clothing.position.y = 1.1;
                        break;
                        
                    default:
                        return null;
                }
                
                clothing.castShadow = true;
                clothing.receiveShadow = true;
                return clothing;
            }
            
            function changeClothing(type, color) {
                // Remove current clothing
                if (currentClothing) {
                    scene.remove(currentClothing);
                }
                
                // Add new clothing
                currentClothing = createClothing(type, color);
                if (currentClothing) {
                    scene.add(currentClothing);
                    
                    // Animate clothing appearance
                    currentClothing.scale.set(0, 0, 0);
                    const targetScale = new THREE.Vector3(1, 1, 1);
                    
                    function animateIn() {
                        currentClothing.scale.lerp(targetScale, 0.1);
                        if (currentClothing.scale.length() < 0.99) {
                            requestAnimationFrame(animateIn);
                        }
                    }
                    animateIn();
                }
            }
            
            function updateModelPose(poseData) {
                if (!model || !poseData) return;
                
                // Update model scale based on shoulder width
                const shoulderWidth = poseData.shoulderWidth || 200;
                const scale = Math.max(0.7, Math.min(1.3, shoulderWidth / 200));
                
                model.scale.set(scale, scale, scale);
                
                // Update clothing scale to match
                if (currentClothing) {
                    currentClothing.scale.set(scale, scale, scale);
                }
                
                // Rotate model based on pose orientation
                if (poseData.rotation) {
                    const targetRotation = poseData.rotation * 0.01;
                    model.rotation.y += (targetRotation - model.rotation.y) * 0.1;
                }
            }
            
            function onWindowResize() {
                camera.aspect = window.innerWidth / window.innerHeight;
                camera.updateProjectionMatrix();
                renderer.setSize(window.innerWidth, window.innerHeight);
            }
            
            function animate() {
                requestAnimationFrame(animate);
                
                // Update controls
                controls.update();
                
                // Auto-rotation when enabled and not being controlled
                if (autoRotationEnabled && !controls.enabled) {
                    if (model) {
                        model.rotation.y += 0.005;
                    }
                }
                
                // Animate clothing
                if (currentClothing) {
                    currentClothing.rotation.y += 0.002;
                }
                
                renderer.render(scene, camera);
            }
            
            // Initialize when DOM is ready
            if (document.readyState === 'loading') {
                document.addEventListener('DOMContentLoaded', initVirtualTryOn);
            } else {
                initVirtualTryOn();
            }
            
            // Expose functions to Flutter
            window.changeClothing = changeClothing;
            window.updateModelPose = updateModelPose;
            window.setAutoRotation = function(enabled) {
                autoRotationEnabled = enabled;
            };
        </script>
    </body>
    </html>
    ''';
  }
  
  Future<void> _updateClothing() async {
    if (widget.selectedItem == null) return;
    
    final clothingType = _mapClothingCategory(widget.selectedItem!.category);
    final clothingColor = widget.selectedItem!.customColor ?? _getDefaultColor(widget.selectedItem!.id);
    
    await _threeJSService.changeClothing(
      type: clothingType,
      color: clothingColor,
    );
  }
  
  String _mapClothingCategory(String category) {
    switch (category) {
      case 'tops':
        return 'tshirt';
      case 'dresses':
        return 'dress';
      case 'outerwear':
        return 'jacket';
      default:
        return 'tshirt';
    }
  }
  
  Color _getDefaultColor(String itemId) {
    switch (itemId) {
      case 'tshirt-blue':
        return Colors.blue;
      case 'tshirt-red':
        return Colors.red;
      case 'hoodie-gray':
        return Colors.grey;
      case 'dress-black':
        return Colors.black;
      case 'jacket-denim':
        return Colors.indigo;
      case 'shirt-formal':
        return Colors.white;
      default:
        return Colors.blue;
    }
  }
  
  @override
  void didUpdateWidget(ThreeJSVirtualTryOnWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Update clothing when selection changes
    if (widget.selectedItem != oldWidget.selectedItem) {
      _updateClothing();
    }
    
    // Update pose when it changes
    if (widget.currentPose != oldWidget.currentPose && widget.currentPose != null) {
      _threeJSService.updatePose(widget.currentPose!);
    }
  }
  
  @override
  void dispose() {
    _threeJSService.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple.withOpacity(0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          children: [
            WebViewWidget(controller: _webViewController),
            
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.8),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.purple),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            
            // 3D Mode indicator
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.view_in_ar, color: Colors.white, size: 16),
                    SizedBox(width: 4),
                    Text(
                      '3D Mode',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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