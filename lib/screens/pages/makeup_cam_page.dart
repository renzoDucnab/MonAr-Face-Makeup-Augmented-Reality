import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera_deep_ar/camera_deep_ar.dart';
import '../../providers/makeup_cam_provider.dart';

class MakeupCamPage extends StatefulWidget {
  const MakeupCamPage({super.key});

  @override
  State<MakeupCamPage> createState() => _MakeupCamPageState();
}

class _MakeupCamPageState extends State<MakeupCamPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<MakeupCamProvider>(context, listen: false);
      provider.requestPermissionsAndInit();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final provider = Provider.of<MakeupCamProvider>(context, listen: false);
    if (state == AppLifecycleState.resumed) {
      provider.resumeCamera(); // resume without disposing
    } else if (state == AppLifecycleState.paused) {
      provider.pauseCamera(); // pause safely without disposing
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget buildPresetItem(
      BuildContext context, String category, String presetName, bool isActive) {
    final provider = Provider.of<MakeupCamProvider>(context, listen: false);
    return GestureDetector(
      onTap: () {
        provider.selectPreset(category, isActive ? null : presetName);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.purple : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Text(
            presetName,
            style: TextStyle(
              color: isActive ? Colors.white : Colors.black,
              fontWeight: isActive ? FontWeight.bold : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildCategoryPresets(BuildContext context, String category,
      Map<String, String> presets, String? selectedValue) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Row(
          children: presets.keys.map((preset) {
            final isActive = selectedValue == preset;
            return buildPresetItem(context, category, preset, isActive);
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MakeupCamProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              // Camera preview
              provider.deepArController == null
                  ? GestureDetector(
                      onTap: () async {
                        await provider.requestPermissionsAndInit();
                      },
                      child: Center(
                        child: Text(
                          provider.status,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 18),
                        ),
                      ),
                    )
                  : DeepArPreview(
                      provider.deepArController!,
                      key: ValueKey(provider.deepArController.hashCode),
                    ),

              // Status label
              Positioned(
                top: 30,
                left: 20,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.black54,
                  child: Text(
                    provider.status,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),

              // Horizontal presets bar with category labels
              if (provider.deepArController != null)
                Positioned(
                  bottom: 20,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    height: 120,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          buildCategoryPresets(
                              context,
                              "Foundation",
                              provider.foundationPresets,
                              provider.selectedFoundation),
                          const SizedBox(width: 12),
                          buildCategoryPresets(context, "Lips",
                              provider.lipsPresets, provider.selectedLips),
                          const SizedBox(width: 12),
                          buildCategoryPresets(
                              context,
                              "Eyeliner",
                              provider.eyelinerPresets,
                              provider.selectedEyeliner),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
