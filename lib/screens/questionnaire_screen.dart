import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'user_screen.dart';
import 'login_screen.dart';

class QuestionnaireScreenPage extends StatefulWidget {
  final String token;
  final String userName;

  const QuestionnaireScreenPage({
    super.key,
    required this.token,
    required this.userName,
  });

  @override
  State<QuestionnaireScreenPage> createState() =>
      _QuestionnaireScreenPageState();
}

class _QuestionnaireScreenPageState extends State<QuestionnaireScreenPage> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  // Each answer can be a String (radio) or List<String> (checkbox)
  Map<int, dynamic> answers = {};
  Map<int, String> otherInputs = {};

  final List<Map<String, dynamic>> _questions = [
    {
      "question": "1. What is your skin type?",
      "choices": ["Oily", "Dry", "Combination", "Normal"],
      "isMultiple": false,
    },
    {
      "question": "2. Do you have any skin concerns?",
      "choices": [
        "Acne/Pimples",
        "Dryness/Flaking",
        "Oily Skin",
        "Redness/Sensitivity",
        "Dark Spots",
        "Others"
      ],
      "isMultiple": true, // multiple-select
    },
    {
      "question": "3. What is your skin texture like most days?",
      "choices": [
        "Smooth and even",
        "Rough or bumpy",
        "Flaky or dry",
        "Oily or shiny",
      ],
      "isMultiple": false,
    },
    {
      "question": "4. How would you describe your skin tone?",
      "choices": ["Fair", "Light", "Medium", "Tan", "Deep", "Others"],
      "isMultiple": false,
      "image": "assets/qa/q4_img.png",
    },
    {
      "question": "5. What is your undertone?",
      "choices": ["Cool", "Warm", "Neutral", "Olive", "Not sure"],
      "isMultiple": false,
      "image": "assets/qa/q5_img.png",
    },
    {
      "question": "6. What kind of makeup look do you prefer?",
      "choices": [
        "Natural Everyday Look",
        "Glam/Party Look",
        "Professional Look",
        "No-Makeup Makeup Look",
        "Others"
      ],
      "isMultiple": false,
    },
    {
      "question": "7. How often do you wear makeup?",
      "choices": ["Daily", "Few times a week", "Occasionally", "Never"],
      "isMultiple": false,
    },
    {
      "question": "8. What is your preferred makeup product?",
      "choices": ["Foundation", "Lipstick", "Mascara", "Blush", "Others"],
      "isMultiple": true, // multiple-select
    },
  ];

  String? userProfileUrl;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final profileData = await _authService.getProfile(widget.token);
    setState(() {
      userProfileUrl = profileData['profile'];
    });
  }

  Future<void> _submitAnswers() async {
    setState(() => _isLoading = true);
    try {
      final Map<int, String> formattedAnswers = answers.map((key, value) {
        if (value is List) {
          // replace "Others" with typed input if exists
          value = value.map((v) {
            if (v.startsWith("Others") &&
                otherInputs[key]?.isNotEmpty == true) {
              return otherInputs[key]!;
            }
            return v;
          }).toList();
          return MapEntry(key, value.join(', '));
        } else {
          if (value.startsWith("Others") &&
              otherInputs[key]?.isNotEmpty == true) {
            return MapEntry(key, otherInputs[key]!);
          }
          return MapEntry(key, value.toString());
        }
      });

      await _authService.submitQuestionnaire(widget.token, formattedAnswers);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Questionnaire submitted successfully!")),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => UserScreen(
            token: widget.token,
            userName: widget.userName,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
    setState(() => _isLoading = false);
  }

  void _onMenuSelected(String value) async {
    if (value == "logout") {
      final result = await _authService.logout();
      if (mounted) {
        if (result["success"]) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result["message"] ?? "Logout failed")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Personal Skin & Makeup Assessment"),
        actions: [
          PopupMenuButton<String>(
            onSelected: _onMenuSelected,
            itemBuilder: (BuildContext context) => const [
              PopupMenuItem(value: "logout", child: Text("Logout")),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: CircleAvatar(
                radius: 16,
                backgroundImage: userProfileUrl != null
                    ? NetworkImage(userProfileUrl!)
                    : null,
                child: userProfileUrl == null
                    ? const Icon(Icons.account_circle, size: 32)
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ..._questions.asMap().entries.map((entry) {
                    int index = entry.key;
                    var question = entry.value;
                    bool isMultiple = question["isMultiple"] ?? false;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (question["image"] != null) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              question["image"],
                              fit: BoxFit.cover,
                            ),
                          ),
                        ],
                        Text(
                          question["question"],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: question["choices"].map<Widget>((choice) {
                              if (isMultiple) {
                                final List<String> selected =
                                    List<String>.from(answers[index] ?? []);
                                final bool isSelected =
                                    selected.contains(choice);
                                return Column(
                                  children: [
                                    CheckboxListTile(
                                      title: Text(choice),
                                      value: isSelected,
                                      onChanged: (bool? value) {
                                        setState(() {
                                          if (value == true) {
                                            selected.add(choice);
                                          } else {
                                            selected.remove(choice);
                                          }
                                          answers[index] = selected;
                                        });
                                      },
                                    ),
                                    if (choice.startsWith("Others") &&
                                        isSelected)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16.0),
                                        child: TextField(
                                          decoration: const InputDecoration(
                                            labelText: "Please specify",
                                          ),
                                          onChanged: (val) {
                                            setState(() {
                                              otherInputs[index] = val;
                                            });
                                          },
                                        ),
                                      ),
                                    const SizedBox(height: 10),
                                  ],
                                );
                              } else {
                                return Column(
                                  children: [
                                    RadioListTile<String>(
                                      title: Text(choice),
                                      value: choice,
                                      groupValue: answers[index],
                                      onChanged: (value) {
                                        setState(() {
                                          answers[index] = value!;
                                        });
                                      },
                                    ),
                                    if (choice.startsWith("Others") &&
                                        answers[index] == choice)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16.0),
                                        child: TextField(
                                          decoration: const InputDecoration(
                                            labelText: "Please specify",
                                          ),
                                          onChanged: (val) {
                                            setState(() {
                                              otherInputs[index] = val;
                                            });
                                          },
                                        ),
                                      ),
                                    const SizedBox(height: 10),
                                  ],
                                );
                              }
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    );
                  }),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: answers.length == _questions.length
                          ? _submitAnswers
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        "Submit",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
