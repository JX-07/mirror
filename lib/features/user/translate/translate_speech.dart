// translate.dart
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';

class TranslateSpeech extends StatefulWidget {
  const TranslateSpeech({super.key});

  @override
  State<TranslateSpeech> createState() => _TranslateSpeechState();
}

class _TranslateSpeechState extends State<TranslateSpeech> {
  // Current selections
  String sourceLang = "English";
  String targetLang = "Malay";

  // Map to link display names to ML Kit Enums
  final Map<String, TranslateLanguage> _languageMap = {
    "English": TranslateLanguage.english,
    "Malay": TranslateLanguage.malay,
    "Spanish": TranslateLanguage.spanish,
    "French": TranslateLanguage.french,
    "German": TranslateLanguage.german,
    "Chinese": TranslateLanguage.chinese,
    "Japanese": TranslateLanguage.japanese,
  };

  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  late OnDeviceTranslator _translator;

  final TextEditingController _textController = TextEditingController();
  String _sourceText = "Speak to translate...";
  String _targetText = "Waiting for translation...";
  // String _translatedText = "Start speaking to translate...";

  @override
  void initState() {
    super.initState();
    _initTranslator();
    _initSpeech();
  }

  void _initSpeech() async {
    // Request permission and initialize
    var status = await Permission.microphone.request();
    if (status.isGranted) {
      bool available = await _speechToText.initialize();
      if (!available) {
        print("Speech recognition not available");
      }
    }
  }


  // Initializes/Re-initializes the translator when language changes
  void _initTranslator() {
    _translator = OnDeviceTranslator(
      sourceLanguage: _languageMap[sourceLang]!,
      targetLanguage: _languageMap[targetLang]!,
    );
  }

  @override
  void dispose() {
    _translator.close();
    _textController.dispose();
    super.dispose();
  }

  // Opens the bottom sheet to select a language
  void _onLanguageSelected(bool isSource) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SizedBox(
          height: 400,
          child: ListView(
            children: _languageMap.keys.map((langName) {
              return ListTile(
                title: Text(langName),
                onTap: () {
                  setState(() {
                    if (isSource) {
                      sourceLang = langName;
                    } else {
                      targetLang = langName;
                    }
                    _initTranslator(); // Re-init with new pair
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _swapLanguages() {
    setState(() {
      String temp = sourceLang;
      sourceLang = targetLang;
      targetLang = temp;
      _initTranslator();
    });
  }

  // The main function tied to your mic button
  void _listen() async {
    if (!_isListening) {
      bool available = await _speechToText.initialize();
      print("Speech initialization successful: $available"); // <-- ADD THIS

      if (available) {
        setState(() => _isListening = true);
        _speechToText.listen(onResult: (result) {
          setState(() {
            // Show the words as you speak so you know it's working!
            _sourceText = result.recognizedWords;
          });
          print("Recognized words: ${result.recognizedWords}"); // <-- ADD THIS
          if (result.finalResult) {
            _performTranslation(result.recognizedWords);
            setState(() => _isListening = false);
          }
        },
          listenOptions: SpeechListenOptions(
            partialResults: true,
            enableHapticFeedback: true,

          ),
        );
      } else {
        print("Speech service not available."); // <-- ADD THIS
      }
    } else {
      setState(() => _isListening = false);
      _speechToText.stop();
      // ...
    }
  }

// 2. Update your translation method
  Future<void> _performTranslation(String input) async {
    // Create a model manager
    final modelManager = OnDeviceTranslatorModelManager();

    // Get the Language Enum (you already have the map)
    final sourceLangEnum = _languageMap[sourceLang]!;

    try {
      // Check if model is already downloaded
      bool isDownloaded = await modelManager.isModelDownloaded(sourceLangEnum.bcpCode);

      if (!isDownloaded) {
        setState(() => _targetText = "Downloading model...");
        // Download the model (Requires Internet)
        await modelManager.downloadModel(sourceLangEnum.bcpCode);
      }

      // Now perform the translation
      final String result = await _translator.translateText(input);
      setState(() {
        _targetText = result;
      });
    } catch (e) {
      print("CRITICAL ERROR: $e");
      setState(() {
        _targetText = "Error: Model might not be downloaded or unsupported.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  _buildLanguageButton(sourceLang, true),
                  const SizedBox(width: 20),
                  IconButton(
                    icon: const Icon(Icons.swap_horiz, color: Colors.blue),
                    onPressed: _swapLanguages,
                  ),
                  const SizedBox(width: 20),
                  _buildLanguageButton(targetLang, false),
                  const Spacer(),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: Transform.rotate(
                      angle: math.pi,
                      child: _buildTranslationArea(source: targetLang, target: sourceLang),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40.0),
                    child: Divider(thickness: 2),
                  ),
                  Expanded(
                    child: _buildTranslationArea(source: sourceLang, target: targetLang),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageButton(String label, bool isSource) {
    return OutlinedButton(
      onPressed: () => _onLanguageSelected(isSource),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.grey, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
    );
  }

  Widget _buildTranslationArea({required String source, required String target}) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(source, style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text(target, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const Spacer(),

          // This displays the current translated text or listening status
          Text(
              _isListening ? "Listening..." : _targetText,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: _isListening ? Colors.orange : Colors.black,
              )
          ),

          const Spacer(),
          Row(
            children: [
              IconButton(icon: const Icon(Icons.copy, size: 20, color: Colors.blueGrey), onPressed: () {}),
              const SizedBox(width: 24),
              IconButton(icon: const Icon(Icons.volume_up, size: 20, color: Colors.blueGrey), onPressed: () {}),
              const Spacer(),

              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: _isListening ? Colors.red : Colors.orange, // Red when listening
                  shape: const CircleBorder(),
                ),
                icon: Icon(
                    _isListening ? Icons.stop : Icons.mic, // Switch icon to Stop
                    color: Colors.white,
                    size: 30
                ),
                onPressed: _listen, // Call the listener method
              ),
            ],
          ),
        ],
      ),
    );
  }
}