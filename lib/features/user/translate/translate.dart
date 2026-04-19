// translate.dart
import 'package:flutter/material.dart';
  //----- JX
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:flutter_open_chinese_convert/flutter_open_chinese_convert.dart';
import 'package:lpinyin/lpinyin.dart';
import 'dart:async';


class TranslateScreen extends StatefulWidget {
  const TranslateScreen({super.key});
  
  //----- JX
  // ------ GZ
import 'dart:math' as math;
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';

class Translate extends StatefulWidget {
  const Translate({super.key});

  @override
  State<Translate> createState() => _TranslateState();
}

class _TranslateState extends State<Translate> {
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
  String _translatedText = "Start speaking to translate...";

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
            _translatedText = result.recognizedWords;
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
        setState(() => _translatedText = "Downloading model...");
        // Download the model (Requires Internet)
        await modelManager.downloadModel(sourceLangEnum.bcpCode);
      }

      // Now perform the translation
      final String result = await _translator.translateText(input);
      setState(() {
        _translatedText = result;
      });
    } catch (e) {
      print("CRITICAL ERROR: $e");
      setState(() {
        _translatedText = "Error: Model might not be downloaded or unsupported.";
      });
    }
  }
  // -------- GZ
  
  // --------------- JX

  @override
  State<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends State<TranslateScreen> {
  String _sourceLanguage = 'English';
  String _targetLanguage = 'Malay';
  final TextEditingController _sourceController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();
  bool _showSourceClear = false;
  String _activeTab = 'Text';
  bool _isTranslating = false;
  String? _detectedLanguageCode;
  Timer? _debounceTimer;
  final _languageIdentifier = LanguageIdentifier(confidenceThreshold: 0.5);
  OnDeviceTranslator? _onDeviceTranslator;
  final _modelManager = OnDeviceTranslatorModelManager();
  bool _isDownloadingModel = false;
  String _targetPinyin = '';
  
  final FlutterTts _flutterTts = FlutterTts();


  final List<String> _languages = [
    'Auto Detect',
    'English',
    'Malay',
    'Chinese (Simplified)',
    'Chinese (Traditional)',
    'Thai',
    'Indonesian'
  ];

  @override
  void initState() {
    super.initState();
    _initTts();
    _sourceController.addListener(_onSourceChanged);
  }

  void _onSourceChanged() {
    setState(() {
      _showSourceClear = _sourceController.text.isNotEmpty;
    });

    if (_sourceController.text.isEmpty) {
      _targetController.clear();
      setState(() {
        _detectedLanguageCode = null;
        _targetPinyin = '';
      });
      return;
    }

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      _handleTranslationAndDetection();
    });
  }

  Future<void> _handleTranslationAndDetection() async {
    final text = _sourceController.text;
    if (text.isEmpty) return;

    try {
      // Language Detection
      final List<IdentifiedLanguage> languages = await _languageIdentifier.identifyPossibleLanguages(text);
      if (languages.isNotEmpty) {
        final topLang = languages.first;
        final currentSourceCode = _getMLKitLangCode(_sourceLanguage);
        
        if (topLang.languageTag != currentSourceCode) {
          setState(() {
            _detectedLanguageCode = topLang.languageTag;
          });
        } else {
          setState(() {
            _detectedLanguageCode = null;
          });
        }
      }

      // Translation
      await _translate(text);
    } catch (e) {
      debugPrint('ML Kit Error: $e');
    }
  }

  Future<void> _translate(String text) async {
    if (text.isEmpty) return;

    setState(() => _isTranslating = true);

    String actualSourceLangName = _sourceLanguage;
    if (_sourceLanguage == 'Auto Detect' && _detectedLanguageCode != null) {
      actualSourceLangName = _getLangNameFromCode(_detectedLanguageCode!) ?? 'English';
    }

    final sourceLang = _getTranslateLanguage(actualSourceLangName);
    final targetLang = _getTranslateLanguage(_targetLanguage);

    try {
      // Check and Download Models
      final bool isSourceDownloaded = await _modelManager.isModelDownloaded(sourceLang.bcpCode);
      final bool isTargetDownloaded = await _modelManager.isModelDownloaded(targetLang.bcpCode);

      if (!isSourceDownloaded || !isTargetDownloaded) {
        setState(() => _isDownloadingModel = true);
        if (!isSourceDownloaded) await _modelManager.downloadModel(sourceLang.bcpCode);
        if (!isTargetDownloaded) await _modelManager.downloadModel(targetLang.bcpCode);
        setState(() => _isDownloadingModel = false);
      }

      // Reuse or Create Translator
      if (_onDeviceTranslator == null || _onDeviceTranslator!.sourceLanguage != sourceLang || _onDeviceTranslator!.targetLanguage != targetLang) {
        _onDeviceTranslator?.close();
        _onDeviceTranslator = OnDeviceTranslator(
          sourceLanguage: sourceLang,
          targetLanguage: targetLang,
        );
      }

      final String response = await _onDeviceTranslator!.translateText(text);
      String finalResult = response;

      if (_targetLanguage == 'Chinese (Traditional)') {
        finalResult = await ChineseConverter.convert(response, S2T());
      }

      if (mounted) {
        setState(() {
          _targetController.text = finalResult;
          
          // Generate Pinyin if target language is Chinese
          if (_targetLanguage.contains('Chinese')) {
            _targetPinyin = PinyinHelper.getPinyin(finalResult, format: PinyinFormat.WITH_TONE_MARK);
          } else {
            _targetPinyin = '';
          }
        });
      }
    } catch (e) {
      debugPrint('Translation Error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isTranslating = false;
          _isDownloadingModel = false;
        });
      }
    }
  }

  TranslateLanguage _getTranslateLanguage(String langName) {
    switch (langName) {
      case 'Malay': return TranslateLanguage.malay;
      case 'Chinese (Simplified)': return TranslateLanguage.chinese;
      case 'Chinese (Traditional)': return TranslateLanguage.chinese;
      case 'Thai': return TranslateLanguage.thai;
      case 'Indonesian': return TranslateLanguage.indonesian;
      case 'English':
      default: return TranslateLanguage.english;
    }
  }

  String _getMLKitLangCode(String langName) {
    switch (langName) {
      case 'Malay': return 'ms';
      case 'Chinese (Simplified)':
      case 'Chinese (Traditional)': return 'zh';
      case 'Thai': return 'th';
      case 'Indonesian': return 'id';
      case 'English':
      default: return 'en';
    }
  }

  String? _getLangNameFromCode(String code) {
    if (code == 'ms') return 'Malay';
    if (code == 'id') return 'Indonesian';
    if (code == 'th') return 'Thai';
    if (code == 'en') return 'English';
    if (code.startsWith('zh')) {
      if (code.contains('Hant')) return 'Chinese (Traditional)';
      return 'Chinese (Simplified)';
    }
    return null;
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  @override
  void dispose() {
    _sourceController.dispose();
    _targetController.dispose();
    _flutterTts.stop();
    _debounceTimer?.cancel();
    _languageIdentifier.close();
    _onDeviceTranslator?.close();
    super.dispose();
  }

  Future<void> _speak(String text, String language) async {
    if (text.isEmpty) return;
    try {
      String langCode = _getLangCode(language);
      
      // Check if language is available
      bool isAvailable = await _flutterTts.isLanguageAvailable(langCode);
      if (isAvailable) {
        await _flutterTts.setLanguage(langCode);
        await _flutterTts.setSpeechRate(0.5);
        await _flutterTts.setVolume(1.0);
        await _flutterTts.setPitch(1.0);
        await _flutterTts.speak(text);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Language $language is not available on this device.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('TTS Error: $e')),
        );
      }
    }
  }

  String _getLangCode(String language) {
    switch (language) {
      case 'Chinese (Simplified)': return 'zh-CN';
      case 'Chinese (Traditional)': return 'zh-TW';
      case 'Malay': return 'ms-MY';
      case 'Thai': return 'th-TH';
      case 'Indonesian': return 'id-ID';
      case 'English':
      default: return 'en-US';
    }
  }

  void _copyToClipboard(String text) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text)).then((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
        );
      }
    });
  }

  Future<void> _shareText(String text) async {
    if (text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter some text to share')),
        );
      }
      return;
    }
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'Translation from KakiTravel',
        ),
      );
    } catch (e) {
      debugPrint('Share Plus Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to share: $e')),
        );
      }
    }
  }

  void _switchLanguages() {
    setState(() {
      final tempLang = _sourceLanguage;
      _sourceLanguage = _targetLanguage;
      _targetLanguage = tempLang;

      final sourceText = _sourceController.text;
      final targetText = _targetController.text;
      
      _sourceController.text = targetText;
      _targetController.text = sourceText;
    });
    // Trigger translation after switch (when already have text)
    if (_sourceController.text.isNotEmpty) {
      _handleTranslationAndDetection();
    }
  }

  void _showLanguageMenu(BuildContext context, bool isSource) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: context,
      position: position,
      constraints: const BoxConstraints(minWidth: 150),
      items: (isSource ? _languages : _languages.where((l) => l != 'Auto Detect')).map((String lang) {
        final bool isSelected = isSource ? (lang == _sourceLanguage) : (lang == _targetLanguage);
        return PopupMenuItem<String>(
          value: lang,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(lang),
              if (isSelected) 
                Icon(Icons.check, size: 18, color: Theme.of(context).colorScheme.primary),
            ],
          ),
        );
      }).toList(),
    ).then((value) {
      if (value != null) {
        setState(() {
          if (isSource) {
            if (value == _targetLanguage) {
              _targetLanguage = _sourceLanguage;
            }
            _sourceLanguage = value;
          } else {
            if (value == _sourceLanguage) {
              _sourceLanguage = _targetLanguage;
            }
            _targetLanguage = value;
          }
        });
        if (_sourceController.text.isNotEmpty) {
          _handleTranslationAndDetection();
        }
      }
    });
  }

  Widget _buildTopButton(String label, IconData icon) {
    bool isActive = _activeTab == label;

    return Expanded(
      child: isActive
          ? ElevatedButton.icon(
              onPressed: () => setState(() => _activeTab = label),
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            )
          : OutlinedButton.icon(
              onPressed: () => setState(() => _activeTab = label),
              icon: Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
              label: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.primary)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: Theme.of(context).colorScheme.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
    );
  }

  Widget _buildLanguageButton(String language, bool isSource) {
    String displayLanguage = language;
    if (isSource && language == 'Auto Detect' && _detectedLanguageCode != null) {
      final detectedName = _getLangNameFromCode(_detectedLanguageCode!);
      if (detectedName != null) {
        displayLanguage = 'Auto ($detectedName)';
      }
    }

    return Expanded(
      child: Builder(
        builder: (context) => GestureDetector(
          onTap: () => _showLanguageMenu(context, isSource),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black12),
            ),
            child: Center(
              child: Text(
                displayLanguage,
                style: Theme.of(context).textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 80.0, 20.0, 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 25,
            children: [
              Text(
                'Translate',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  shadows: [
                    const Shadow(
                      blurRadius: 1.2,
                      offset: Offset(1.3, 1.4),
                      color: Colors.black38,
                    ),
                  ],
                ),
              ),
              Row(
                spacing: 12,
                children: [
                  _buildTopButton('Text', Icons.text_fields_rounded),
                  _buildTopButton('Conversation', Icons.chat_outlined),
                ],
              ),
              if (_activeTab == 'Text') ...[
                Row(
                  children: [
                    _buildLanguageButton(_sourceLanguage, true),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: IconButton(
                        icon: Icon(Icons.compare_arrows_rounded, color: Theme.of(context).colorScheme.primary),
                        onPressed: _switchLanguages,
                      ),
                    ),
                    _buildLanguageButton(_targetLanguage, false),
                  ],
                ),
                if (_detectedLanguageCode != null && _getLangNameFromCode(_detectedLanguageCode!) != null && _getLangNameFromCode(_detectedLanguageCode!) != _sourceLanguage)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer.withAlpha(50),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withAlpha(50)),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Icon(Icons.info_outline, size: 20, color: Theme.of(context).colorScheme.primary),
                        Expanded(
                          child: Text(
                            'Detected ${_getLangNameFromCode(_detectedLanguageCode!)}. Change original language?',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _sourceLanguage = _getLangNameFromCode(_detectedLanguageCode!)!;
                              _detectedLanguageCode = null;
                            });
                            _handleTranslationAndDetection();
                          },
                          child: Text(
                            'Switch',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                _buildTranslationBox(
                  context,
                  title: _sourceLanguage,
                  controller: _sourceController,
                  hint: 'Type here to start translating!',
                  showClear: _showSourceClear,
                  onClear: () => _sourceController.clear(),
                  actions: [
                    IconButton(
                      onPressed: () => _speak(_sourceController.text, _sourceLanguage), 
                      icon: Icon(Icons.volume_up_outlined, size: 22, color: Theme.of(context).colorScheme.primary)
                    ),
                    IconButton(
                      onPressed: () => _copyToClipboard(_sourceController.text), 
                      icon: Icon(Icons.copy_rounded, size: 22, color: Theme.of(context).colorScheme.primary)
                    ),
                  ],
                ),
                _buildTranslationBox(
                  context,
                  title: _targetLanguage,
                  controller: _targetController,
                  hint: 'Translated Text',
                  isReadOnly: true,
                  actions: [
                    IconButton(
                      onPressed: () => _speak(_targetController.text, _targetLanguage), 
                      icon: Icon(Icons.volume_up_outlined, size: 22, color: Theme.of(context).colorScheme.primary)
                    ),
                    IconButton(
                      onPressed: () => _copyToClipboard(_targetController.text), 
                      icon: Icon(Icons.copy_rounded, size: 22, color: Theme.of(context).colorScheme.primary)
                    ),
                    IconButton(
                      onPressed: () => _shareText(_targetController.text), 
                      icon: Icon(Icons.share_outlined, size: 22, color: Theme.of(context).colorScheme.primary)
                    ),
                  ],
                ),
              ] else ...[
                // REPLACE THIS PART WITH CONVERSATION !!
                Placeholder(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTranslationBox(
    BuildContext context, {
    required String title,
    TextEditingController? controller,
    required String hint,
    bool showClear = false,
    VoidCallback? onClear,
    bool isReadOnly = false,
    List<Widget> actions = const [],
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 15,
      children: [
        Row(
          spacing: 10,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
            Expanded(
              child: Divider(thickness: 2, color: Theme.of(context).colorScheme.primary),
            ),
          ],
        ),
        Stack(
          children: [
            TextField(
              controller: controller,
              readOnly: isReadOnly,
              maxLines: 5,
              minLines: 3,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: Theme.of(context).textTheme.headlineSmall,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.black54),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.only(right: 30),
              ),
            ),
            if (isReadOnly && _targetPinyin.isNotEmpty && title.contains('Chinese'))
              Positioned(
                bottom: 0,
                left: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    _targetPinyin,
                    style: TextStyle(
                      fontSize: 20,
                      color:
                      Theme.of(context).colorScheme.primary.withAlpha(180),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            if ((_isTranslating || _isDownloadingModel) && isReadOnly)
              Positioned(
                left: 0,
                top: 10,
                child: Row(
                  children: [
                    const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    if (_isDownloadingModel)
                      Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: Text(
                          'Downloading models...',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.primary),
                        ),
                      ),
                  ],
                ),
              ),
            if (showClear)
              Positioned(
                right: 0,
                top: 0,
                child: IconButton(
                  icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                  onPressed: onClear,
                ),
              ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: actions,
        ),
      ],
    );
  }
}
  
  // ------ JX 

// ------ GZ PART 
  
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
              _isListening ? "Listening..." : _translatedText,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: _isListening ? Colors.orange : Colors.black, // Subtle hint of activity
              )
          ),

          const Spacer(),
          Row(
            children: [
              IconButton(icon: const Icon(Icons.copy, size: 20, color: Colors.blueGrey), onPressed: () {}),
              const SizedBox(width: 24),
              IconButton(icon: const Icon(Icons.volume_up, size: 20, color: Colors.blueGrey), onPressed: () {}),
              const Spacer(),

              // Updated Mic Button with state logic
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
