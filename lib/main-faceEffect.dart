import 'dart:io';

import 'package:camera_deep_ar/camera_deep_ar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'services/deep_ar_config.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final deepArController = CameraDeepArController(config);
  String _platformVersion = 'Unknown';
  bool isRecording = false;
  CameraMode cameraMode = config.cameraMode;
  DisplayMode displayMode = config.displayMode;

  // 🖌️ Makeup categories (replace paths with your DeepAR assets)
  Map<String, List<Map<String, dynamic>>> makeupOptions = {
    "Lipstick": [
      {"color": Colors.red, "asset": "assets/effects/Stallone.deepar"},
      {"color": Colors.pink, "asset": "assets/makeup/lipstick_pink"},
      {"color": Colors.deepPurple, "asset": "assets/makeup/lipstick_purple"},
      {"color": Colors.brown, "asset": "assets/makeup/lipstick_brown"},
    ],
    "Blush": [
      {"color": Colors.pinkAccent, "asset": "assets/makeup/blush_pink"},
      {"color": Colors.orangeAccent, "asset": "assets/makeup/blush_orange"},
      {"color": Colors.redAccent, "asset": "assets/makeup/blush_red"},
    ],
    "Eyebrow": [
      {"color": Colors.black, "asset": "assets/makeup/eyebrow_black"},
      {"color": Colors.brown, "asset": "assets/makeup/eyebrow_brown"},
      {"color": Colors.grey, "asset": "assets/makeup/eyebrow_grey"},
    ],
  };

  String selectedCategory = "Lipstick";

  @override
  void initState() {
    super.initState();
    CameraDeepArController.checkPermissions();
    deepArController.setEventHandler(
      DeepArEventHandler(
        onCameraReady: (v) {
          _platformVersion = "onCameraReady $v";
          setState(() {});
        },
        onSnapPhotoCompleted: (v) {
          _platformVersion = "onSnapPhotoCompleted $v";
          setState(() {});
        },
        onVideoRecordingComplete: (v) {
          _platformVersion = "onVideoRecordingComplete $v";
          setState(() {});
        },
        onSwitchEffect: (v) {
          _platformVersion = "onSwitchEffect $v";
          setState(() {});
        },
      ),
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
          title: const Text('Makeup AR Filter'),
          backgroundColor: Colors.purple,
        ),
        body: Stack(
          children: [
            DeepArPreview(deepArController),

            // 🖌️ Makeup Controls
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                padding: EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_platformVersion',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    SizedBox(height: 10),

                    // Category Selector
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: makeupOptions.keys.map((category) {
                        bool active = selectedCategory == category;
                        return ChoiceChip(
                          label: Text(
                            category,
                            style: TextStyle(
                              color: active ? Colors.white : Colors.black,
                              fontWeight: active ? FontWeight.bold : null,
                            ),
                          ),
                          selected: active,
                          selectedColor: Colors.purple,
                          backgroundColor: Colors.white,
                          onSelected: (val) {
                            setState(() {
                              selectedCategory = category;
                            });
                          },
                        );
                      }).toList(),
                    ),

                    SizedBox(height: 10),

                    // Color Buttons for selected category
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: makeupOptions[selectedCategory]!
                            .map((opt) => GestureDetector(
                                  onTap: () {
                                    if (!deepArController.value.isInitialized)
                                      return;
                                    deepArController.switchEffect(
                                        CameraMode.effect, opt["asset"]);
                                  },
                                  child: Container(
                                    margin: EdgeInsets.symmetric(horizontal: 6),
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: opt["color"],
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                  ),
                                ))
                            .toList(),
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
