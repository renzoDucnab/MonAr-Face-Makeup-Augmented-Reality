import 'package:flutter/material.dart';
import 'package:camera_deep_ar/camera_deep_ar.dart';
import 'services/deep_ar_config.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with SingleTickerProviderStateMixin {
  late CameraDeepArController deepArController;
  String status = "Initializing...";

  // Current selections (null = no selection)
  String? selectedLips;
  String? selectedBlush;
  String? selectedEyeliner;
  String? selectedEyelashes;

  // Toggle states
  bool showLips = false;
  bool showBlush = false;
  bool showEyeliner = false;
  bool showEyelashes = false;

  // Makeup options
  Map<String, String> lipsPresets = {
    "Red-Lips": "assets/faceMakeup/red-lips.deepar",
    "Pink-Lips": "assets/faceMakeup/pink-lips.deepar",
    "Gray-Lips": "assets/faceMakeup/gray-lips.deepar",
    "Black-Lips": "assets/faceMakeup/black-lips.deepar",
  };

  Map<String, String> blushPresets = {
    "Glowing": "assets/faceMakeup/foundation-glowing.deepar",
    "Light-Blush": "assets/faceMakeup/foundation-light-blush.deepar",
    "Gelid": "assets/faceMakeup/foundation-gelid.deepar",
    "Rosy": "assets/faceMakeup/foundation-rosy.deepar",
  };

  Map<String, String> eyelinerPresets = {
    "Eye-Liner": "assets/faceMakeup/eye-liner.deepar",
    // "Luxe": "assets/faceMakeup/eyeliner-luxe.deepar",
  };

  // Map<String, String> eyelashesPresets = {
  //   "Gorgeous": "assets/faceMakeup/eyelashes-gorgeous.deepar",
  //   "Sexy": "assets/faceMakeup/eyelashes-sexy.deepar",
  // };

  @override
  void initState() {
    super.initState();
    CameraDeepArController.checkPermissions();

    deepArController = CameraDeepArController(config);

    deepArController.setEventHandler(
      DeepArEventHandler(
        onCameraReady: (isReady) async {
          setState(() => status = "Camera Ready");
        },
        onSwitchEffect: (effect) {
          setState(() => status = "Preset Applied");
        },
        onSnapPhotoCompleted: (path) {
          setState(() => status = "Photo saved: $path");
        },
        onVideoRecordingComplete: (path) {
          setState(() => status = "Video saved: $path");
        },
      ),
    );
  }

  Future<void> _applyPreset(String? assetPath) async {
    try {
      if (assetPath != null) {
        await deepArController.switchEffect(CameraMode.effect, assetPath);
      } else {
        // If null, remove effect
        await deepArController.switchEffect(CameraMode.effect, "");
      }
    } catch (e) {
      print('Error applying preset: $e');
    }
  }

  Widget buildPresetSelector(
      String title,
      Map<String, String> presets,
      String? selectedValue,
      bool showCategory,
      VoidCallback toggleCategory,
      Function(String?) onSelect) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: toggleCategory,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            color: Colors.black26,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
                Icon(
                  showCategory
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: showCategory
              ? SizedBox(
                  height: 60,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: presets.keys.map((presetName) {
                      bool isActive = selectedValue == presetName;
                      return GestureDetector(
                        onTap: () {
                          if (isActive) {
                            onSelect(null); // Unselect
                            _applyPreset(null);
                          } else {
                            onSelect(presetName);
                            _applyPreset(presets[presetName]!);
                          }
                        },
                        child: Container(
                          margin:
                              EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.purple : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Text(
                              presetName,
                              style: TextStyle(
                                  color: isActive ? Colors.white : Colors.black,
                                  fontWeight:
                                      isActive ? FontWeight.bold : null),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                )
              : SizedBox.shrink(),
        ),
      ],
    );
  }

  @override
  void dispose() {
    deepArController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text('Makeup AR Filter'),
          backgroundColor: Colors.purple,
        ),
        body: Stack(
          children: [
            DeepArPreview(deepArController),
            Positioned(
              top: 30,
              left: 20,
              child: Container(
                padding: EdgeInsets.all(8),
                color: Colors.black54,
                child: Text(
                  status,
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 10),
                color: Colors.black54,
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      buildPresetSelector(
                        "Lips",
                        lipsPresets,
                        selectedLips,
                        showLips,
                        () => setState(() => showLips = !showLips),
                        (value) => setState(() => selectedLips = value),
                      ),
                      buildPresetSelector(
                        "Blush",
                        blushPresets,
                        selectedBlush,
                        showBlush,
                        () => setState(() => showBlush = !showBlush),
                        (value) => setState(() => selectedBlush = value),
                      ),
                      buildPresetSelector(
                        "Eyeliner",
                        eyelinerPresets,
                        selectedEyeliner,
                        showEyeliner,
                        () => setState(() => showEyeliner = !showEyeliner),
                        (value) => setState(() => selectedEyeliner = value),
                      ),
                      // buildPresetSelector(
                      //   "Eyelashes",
                      //   eyelashesPresets,
                      //   selectedEyelashes,
                      //   showEyelashes,
                      //   () => setState(() => showEyelashes = !showEyelashes),
                      //   (value) => setState(() => selectedEyelashes = value),
                      // ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
