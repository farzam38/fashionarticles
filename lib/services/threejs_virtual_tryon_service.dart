import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Service for integrating Three.js-based 3D virtual try-on
/// Based on Qingcsai/3DVirtualTryOn repository approach
class ThreeJSVirtualTryOnService {
  late WebViewController _webViewController;
  bool _isInitialized = false;
  
  // Callback for pose updates
  Function(Map<String, dynamic>)? onPoseUpdate;
  
  /// Initialize the Three.js virtual try-on system
  Future<void> initialize(WebViewController controller) async {
    _webViewController = controller;
    
    // Load the Three.js virtual try-on scene
    await _loadVirtualTryOnScene();
    
    _isInitialized = true;
  }
  
  /// Load the 3D virtual try-on scene
  Future<void> _loadVirtualTryOnScene() async {
    const String threeJSCode = '''
      // Initialize Three.js scene for virtual try-on
      let scene, camera, renderer, model, clothingMesh;
      let raycaster = new THREE.Raycaster();
      let mouse = new THREE.Vector2();
      let currentClothing = null;
      
      function initVirtualTryOn() {
        // Scene setup
        scene = new THREE.Scene();
        scene.background = new THREE.Color(0x000000);
        
        // Camera setup
        camera = new THREE.PerspectiveCamera(75, window.innerWidth / window.innerHeight, 0.1, 1000);
        camera.position.set(0, 1.6, 3);
        
        // Renderer setup
        renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
        renderer.setSize(window.innerWidth, window.innerHeight);
        renderer.shadowMap.enabled = true;
        renderer.shadowMap.type = THREE.PCFSoftShadowMap;
        renderer.outputEncoding = THREE.sRGBEncoding;
        
        document.body.appendChild(renderer.domElement);
        
        // Lighting
        const ambientLight = new THREE.AmbientLight(0xffffff, 0.6);
        scene.add(ambientLight);
        
        const directionalLight = new THREE.DirectionalLight(0xffffff, 0.8);
        directionalLight.position.set(10, 10, 5);
        directionalLight.castShadow = true;
        scene.add(directionalLight);
        
        // Load 3D human model
        loadHumanModel();
        
        // Add event listeners
        window.addEventListener('resize', onWindowResize);
        renderer.domElement.addEventListener('mousemove', onMouseMove);
        renderer.domElement.addEventListener('click', onMouseClick);
        
        // Start render loop
        animate();
      }
      
      function loadHumanModel() {
        // Create a basic human-like figure using primitives
        const humanGroup = new THREE.Group();
        
        // Head
        const headGeometry = new THREE.SphereGeometry(0.15, 16, 16);
        const headMaterial = new THREE.MeshLambertMaterial({ color: 0xffdbac });
        const head = new THREE.Mesh(headGeometry, headMaterial);
        head.position.y = 1.7;
        head.castShadow = true;
        humanGroup.add(head);
        
        // Torso
        const torsoGeometry = new THREE.CylinderGeometry(0.2, 0.25, 0.8, 8);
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
        leftArm.rotation.z = 0.3;
        leftArm.castShadow = true;
        humanGroup.add(leftArm);
        
        const rightArm = new THREE.Mesh(armGeometry, armMaterial);
        rightArm.position.set(0.35, 1.0, 0);
        rightArm.rotation.z = -0.3;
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
            clothingGeometry = new THREE.CylinderGeometry(0.22, 0.27, 0.6, 8);
            clothingMaterial = new THREE.MeshLambertMaterial({ 
              color: color,
              transparent: true,
              opacity: 0.9
            });
            clothing = new THREE.Mesh(clothingGeometry, clothingMaterial);
            clothing.position.y = 1.1;
            break;
            
          case 'dress':
            clothingGeometry = new THREE.CylinderGeometry(0.22, 0.4, 1.2, 8);
            clothingMaterial = new THREE.MeshLambertMaterial({ 
              color: color,
              transparent: true,
              opacity: 0.9
            });
            clothing = new THREE.Mesh(clothingGeometry, clothingMaterial);
            clothing.position.y = 0.8;
            break;
            
          case 'jacket':
            clothingGeometry = new THREE.CylinderGeometry(0.25, 0.3, 0.7, 8);
            clothingMaterial = new THREE.MeshLambertMaterial({ 
              color: color,
              transparent: true,
              opacity: 0.8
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
        }
      }
      
      function updateModelPose(poseData) {
        if (!model || !poseData) return;
        
        // Update model position and rotation based on pose data
        const shoulderWidth = poseData.shoulderWidth || 1.0;
        const scale = Math.max(0.8, Math.min(1.2, shoulderWidth / 200));
        
        model.scale.set(scale, scale, scale);
        
        // Rotate model based on pose orientation
        if (poseData.rotation) {
          model.rotation.y = poseData.rotation * 0.01;
        }
      }
      
      function onMouseMove(event) {
        mouse.x = (event.clientX / window.innerWidth) * 2 - 1;
        mouse.y = -(event.clientY / window.innerHeight) * 2 + 1;
        
        // Raycast for hover effects
        raycaster.setFromCamera(mouse, camera);
        const intersects = raycaster.intersectObjects(scene.children, true);
        
        if (intersects.length > 0) {
          document.body.style.cursor = 'pointer';
        } else {
          document.body.style.cursor = 'default';
        }
      }
      
      function onMouseClick(event) {
        raycaster.setFromCamera(mouse, camera);
        const intersects = raycaster.intersectObjects(scene.children, true);
        
        if (intersects.length > 0) {
          const object = intersects[0].object;
          
          // Handle clothing interaction
          if (object === currentClothing) {
            // Animate clothing
            animateClothing(object);
          }
        }
      }
      
      function animateClothing(clothing) {
        // Simple animation - scale pulse
        const originalScale = clothing.scale.clone();
        
        const animate = () => {
          clothing.scale.multiplyScalar(1.05);
          
          setTimeout(() => {
            clothing.scale.copy(originalScale);
          }, 200);
        };
        
        animate();
      }
      
      function onWindowResize() {
        camera.aspect = window.innerWidth / window.innerHeight;
        camera.updateProjectionMatrix();
        renderer.setSize(window.innerWidth, window.innerHeight);
      }
      
      function animate() {
        requestAnimationFrame(animate);
        
        // Rotate model slowly for better viewing
        if (model) {
          model.rotation.y += 0.005;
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
    ''';
    
    await _webViewController.runJavaScript(threeJSCode);
  }
  
  /// Change clothing on the 3D model
  Future<void> changeClothing({
    required String type,
    required Color color,
  }) async {
    if (!_isInitialized) return;
    
    final colorHex = '0x${color.value.toRadixString(16).substring(2)}';
    
    await _webViewController.runJavaScript('''
      if (window.changeClothing) {
        window.changeClothing('$type', $colorHex);
      }
    ''');
  }
  
  /// Update 3D model pose based on ML Kit pose detection
  Future<void> updatePose(Pose pose) async {
    if (!_isInitialized) return;
    
    final poseData = _convertPoseToThreeJS(pose);
    final poseJson = jsonEncode(poseData);
    
    await _webViewController.runJavaScript('''
      if (window.updateModelPose) {
        window.updateModelPose($poseJson);
      }
    ''');
    
    // Notify listeners
    onPoseUpdate?.call(poseData);
  }
  
  /// Convert ML Kit pose to Three.js format
  Map<String, dynamic> _convertPoseToThreeJS(Pose pose) {
    final landmarks = pose.landmarks;
    
    // Calculate shoulder width
    final leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = landmarks[PoseLandmarkType.rightShoulder];
    
    double shoulderWidth = 200.0; // Default
    if (leftShoulder != null && rightShoulder != null) {
      shoulderWidth = (leftShoulder.x - rightShoulder.x).abs();
    }
    
    // Calculate body rotation
    double rotation = 0.0;
    if (leftShoulder != null && rightShoulder != null) {
      final deltaY = rightShoulder.y - leftShoulder.y;
      final deltaX = rightShoulder.x - leftShoulder.x;
      rotation = math.atan2(deltaY, deltaX) * 180 / math.pi;
    }
    
    return {
      'shoulderWidth': shoulderWidth,
      'rotation': rotation,
      'leftShoulder': leftShoulder != null 
          ? {'x': leftShoulder.x, 'y': leftShoulder.y}
          : null,
      'rightShoulder': rightShoulder != null
          ? {'x': rightShoulder.x, 'y': rightShoulder.y}
          : null,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
  }
  
  /// Take screenshot of the 3D scene
  Future<Uint8List?> captureScreenshot() async {
    if (!_isInitialized) return null;
    
    try {
      final result = await _webViewController.runJavaScriptReturningResult('''
        (function() {
          if (renderer && renderer.domElement) {
            return renderer.domElement.toDataURL('image/png');
          }
          return null;
        })();
      ''');
      
      if (result != null && result.toString().startsWith('data:image')) {
        final base64Data = result.toString().split(',')[1];
        return base64Decode(base64Data);
      }
    } catch (e) {
      print('Screenshot capture error: $e');
    }
    
    return null;
  }
  
  /// Set camera position for better viewing angles
  Future<void> setCameraPosition({
    required double x,
    required double y,
    required double z,
  }) async {
    if (!_isInitialized) return;
    
    await _webViewController.runJavaScript('''
      if (camera) {
        camera.position.set($x, $y, $z);
        camera.lookAt(0, 1, 0);
      }
    ''');
  }
  
  /// Enable/disable auto-rotation of the model
  Future<void> setAutoRotation(bool enabled) async {
    if (!_isInitialized) return;
    
    await _webViewController.runJavaScript('''
      window.autoRotationEnabled = $enabled;
    ''');
  }
  
  /// Add lighting effects
  Future<void> updateLighting({
    required double intensity,
    required Color color,
  }) async {
    if (!_isInitialized) return;
    
    final colorHex = '0x${color.value.toRadixString(16).substring(2)}';
    
    await _webViewController.runJavaScript('''
      if (scene) {
        const lights = scene.children.filter(child => child.isLight);
        lights.forEach(light => {
          if (light.isDirectionalLight) {
            light.intensity = $intensity;
            light.color.setHex($colorHex);
          }
        });
      }
    ''');
  }
  
  /// Dispose resources
  void dispose() {
    _isInitialized = false;
    onPoseUpdate = null;
  }
}