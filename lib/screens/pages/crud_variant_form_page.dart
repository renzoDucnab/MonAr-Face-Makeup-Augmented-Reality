import 'package:flutter/material.dart';
import '../../services/variations_service.dart';

class VariantFormPage extends StatefulWidget {
  final String token;
  final String? initialType;
  final List<Map<String, dynamic>>? initialOptions;

  const VariantFormPage({
    super.key,
    required this.token,
    this.initialType,
    this.initialOptions,
  });

  @override
  State<VariantFormPage> createState() => _VariantFormPageState();
}

class _VariantFormPageState extends State<VariantFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  late VariationService _variationService;
  bool _hasChanges = false;

  late TextEditingController _typeController;
  late List<Map<String, dynamic>> _options;

  @override
  void initState() {
    super.initState();
    _variationService = VariationService(token: widget.token);
    _typeController = TextEditingController(text: widget.initialType ?? "");

    _options = (widget.initialOptions ??
            [
              {"id": null, "option": ""}
            ])
        .map((o) => {
              "id": o["id"],
              "controller": TextEditingController(text: o["option"] ?? "")
            })
        .toList();
  }

  void _addOption() {
    setState(() {
      _options.add({"id": null, "controller": TextEditingController()});
      _hasChanges = true;
    });
  }

  Future<void> _removeOption(int index) async {
    final currentOption = _options[index];
    final optionId = currentOption["id"];

    // Not saved yet → just remove locally
    if (optionId == null) {
      setState(() => _options.removeAt(index));
      return;
    }

    // Ask for confirmation
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Option"),
        content: const Text(
            "Are you sure you want to delete this variation option? This cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      final result = await _variationService.deleteVariationOption(optionId);

      if (result["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Option deleted successfully (ID: $optionId)")),
        );
        setState(() {
          _options.removeAt(index);
          _hasChanges = true; // ✅ mark as changed
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Failed to delete: ${result["message"] ?? "Unknown error"}",
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Delete error: $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    String type = _typeController.text.trim();

    List<Map<String, dynamic>> optionsToSend = _options
        .map((o) {
          final map = {
            "variation_type": type,
            "variation_option": o["controller"].text.trim(),
          };
          if (o["id"] != null) map["id"] = o["id"];
          return map;
        })
        .where((o) => (o["variation_option"] ?? "").isNotEmpty)
        .toList();

    if (type.isEmpty || optionsToSend.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text("Please add a variation type and at least one option.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = widget.initialType != null
          ? await _variationService.updateVariations(
              variations: optionsToSend,
              deletedIds: const [], // ✅ always send an array
            )
          : await _variationService.addVariations(variations: optionsToSend);

      setState(() => _isLoading = false);

      if (result["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Variant saved successfully.")),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(result["message"] ?? "Failed to save variant.")),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _hasChanges); // ✅ return true if changed
        return false; // prevent double pop
      },
      child: Scaffold(
        appBar: AppBar(
          title:
              Text(widget.initialType != null ? "Edit Variant" : "Add Variant"),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _typeController,
                        decoration: const InputDecoration(
                          labelText: "Variation Type",
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _options.length,
                        itemBuilder: (context, index) {
                          final id = _options[index]["id"];
                          return Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _options[index]["controller"],
                                  decoration: InputDecoration(
                                    labelText: id != null
                                        ? "Option $id"
                                        : "Option ${index + 1}",
                                  ),
                                ),
                              ),
                              IconButton(
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                onPressed: _options.isNotEmpty
                                    ? () => _removeOption(index)
                                    : null,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _addOption,
                        icon: const Icon(Icons.add),
                        label: const Text("Add Option"),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.save),
                        label: const Text("Save Variant"),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
