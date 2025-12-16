// MakeupCamProvider.dart
import 'package:flutter/material.dart';
import 'package:camera_deep_ar/camera_deep_ar.dart';
import '../services/deep_ar_service.dart';
import 'package:permission_handler/permission_handler.dart';

class MakeupCamProvider extends ChangeNotifier {
  CameraDeepArController? deepArController;
  String status = "Tap to enable camera";

  // Current selections
  String? selectedLips;
  String? selectedFoundation;
  String? selectedEyeliner;

  // Presets
  final Map<String, String> lipsPresets = {
    "Red-Lips": "assets/faceMakeup/red-lips.deepar",
    "Pink-Lips": "assets/faceMakeup/pink-lips.deepar",
    // "Gray-Lips": "assets/faceMakeup/gray-lips.deepar",
    // "Black-Lips": "assets/faceMakeup/black-lips.deepar",
  };

  final Map<String, String> foundationPresets = {
    "Porcelain": "assets/faceMakeup/porcelain.deepar",
    "Ivory": "assets/faceMakeup/ivory.deepar",
    "Light Beige": "assets/faceMakeup/lightbeige.deepar",
    "Nude": "assets/faceMakeup/nude.deepar",
    "Honey": "assets/faceMakeup/honey.deepar",
    //"Almond": "assets/faceMakeup/almond.deepar",
    //"Caramel": "assets/faceMakeup/caramel.deepar",
    //"Espresso": "assets/faceMakeup/espresso.deepar",
    //"Mocha": "assets/faceMakeup/mocha.deepar",
    "Warm Sand": "assets/faceMakeup/warmsand.deepar",
  };

  final Map<String, String> eyelinerPresets = {
    "Eye-Liner": "assets/faceMakeup/eye-liner.deepar",
  };

  Future<void> pauseCamera() async {
    status = "Camera paused";
    notifyListeners();
  }

  Future<void> resumeCamera() async {
    if (deepArController == null) {
      await requestPermissionsAndInit();
    } else {
      status = "Camera resumed";
      notifyListeners();
    }
  }

  /// Request permissions and initialize camera
  Future<void> requestPermissionsAndInit() async {
    status = "Requesting permissions...";
    notifyListeners();

    final statusCamera = await Permission.camera.request();
    final statusMic = await Permission.microphone.request();

    if (!statusCamera.isGranted || !statusMic.isGranted) {
      status = "Camera or microphone permission denied!";
      notifyListeners();
      return;
    }

    // 🔥 Dispose old controller safely
    if (deepArController != null) {
      final oldController = deepArController;
      deepArController = null;
      notifyListeners(); // remove old preview first
      Future.microtask(() => oldController?.dispose());
    }

    try {
      deepArController = CameraDeepArController(config);
      deepArController!.setEventHandler(
        DeepArEventHandler(
          onCameraReady: (isReady) async {
            status = "Camera Ready";
            notifyListeners();

            // Delay effect application to ensure frames are ready
            Future.delayed(const Duration(seconds: 1), () async {
              if (deepArController != null) {
                try {
                  await deepArController!.switchEffect(
                    CameraMode.effect,
                    "assets/faceMakeup/baseBeauty.deepar",
                  );
                  status = "Base beauty applied";
                  notifyListeners();
                } catch (e) {
                  status = "Failed to apply base effect";
                  notifyListeners();
                  debugPrint("Error applying base effect: $e");
                }
              }
            });
          },
          onSwitchEffect: (_) {
            status = "Effect Applied";
            notifyListeners();
          },
          onSnapPhotoCompleted: (path) {
            status = "Photo saved: $path";
            notifyListeners();
          },
          onVideoRecordingComplete: (path) {
            status = "Video saved: $path";
            notifyListeners();
          },
        ),
      );

      status = "Initializing camera...";
      notifyListeners();
    } catch (e) {
      status = "Camera initialization failed";
      notifyListeners();
      debugPrint("Error initializing camera: $e");
    }
  }

  Future<void> applyPreset(String? assetPath, String category) async {
    if (deepArController == null) return;

    try {
      if (assetPath != null) {
        await deepArController!.switchEffect(CameraMode.effect, assetPath);
        status = "Applied $category";
      } else {
        await deepArController!.switchEffect(
          CameraMode.effect,
          "assets/faceMakeup/baseBeauty.deepar",
        );
        status = "Removed $category";
      }
      notifyListeners();
    } catch (e) {
      status = "Failed to apply $category";
      notifyListeners();
      debugPrint("Error applying preset $category: $e");
    }
  }

  void selectPreset(String category, String? presetName) {
    switch (category) {
      case "Lips":
        selectedLips = presetName;
        break;
      case "Foundation":
        selectedFoundation = presetName;
        break;
      case "Eyeliner":
        selectedEyeliner = presetName;
        break;
    }

    String? path;
    switch (category) {
      case "Lips":
        path = presetName != null ? lipsPresets[presetName] : null;
        break;
      case "Foundation":
        path = presetName != null ? foundationPresets[presetName] : null;
        break;
      case "Eyeliner":
        path = presetName != null ? eyelinerPresets[presetName] : null;
        break;
    }

    applyPreset(path, category);
  }

  Future<void> clearCameraAndPermissions() async {
    if (deepArController != null) {
      final oldController = deepArController;
      deepArController = null;
      notifyListeners();
      Future.microtask(() => oldController?.dispose());
    }

    selectedLips = null;
    selectedFoundation = null;
    selectedEyeliner = null;

    status = "Camera disabled. Tap to enable camera.";
    notifyListeners();
  }

  @override
  void dispose() {
    if (deepArController != null) {
      final oldController = deepArController;
      deepArController = null;
      Future.microtask(() => oldController?.dispose());
    }
    super.dispose();
  }
}
