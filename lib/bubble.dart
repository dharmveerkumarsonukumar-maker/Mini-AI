import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:torch_light/torch_light.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';

const String groqApiKey = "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";

class FloatingBubbleWidget extends StatefulWidget {
  const FloatingBubbleWidget({super.key});
  @override
  State<FloatingBubbleWidget> createState() => _FloatingBubbleWidgetState();
}

class _FloatingBubbleWidgetState extends State<FloatingBubbleWidget> {
  bool isExpanded = false;
  String statusText = "हाँ भाई, बोलो क्या करना है?";
  final TextEditingController _txtCtrl = TextEditingController();
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool isListening = false;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage("hi-IN");
    _tts.setSpeechRate(0.5);
  }

  Future<void> _speak(String text) async {
    setState(() => statusText = text);
    await _tts.speak(text);
  }

  Future<void> _listenVoice() async {
    if (await _speech.initialize()) {
      setState(() => isListening = true);
      _speech.listen(
        localeId: "hi_IN",
        onResult: (val) {
          if (val.finalResult) {
            setState(() => isListening = false);
            _processCommand(val.recognizedWords);
          }
        },
      );
    }
  }

  // फोन में इंस्टॉल हजारों ऐप्स/गेम्स में से किसी को भी ढूंढकर खोलना
  Future<bool> _openAnyPhoneApp(String appName) async {
    List<AppInfo> apps = await InstalledApps.getInstalledApps(true, true);
    String target = appName.toLowerCase().trim();
    for (var app in apps) {
      if (app.name.toLowerCase().contains(target)) {
        await InstalledApps.startApp(app.packageName);
        return true;
      }
    }
    return false;
  }

  Future<void> _processCommand(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => statusText = "सोच रहा हूँ भाई...");

    try {
      String apiUrl = "https://groq.com" + "chat/completions";
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Authorization": "Bearer $groqApiKey", "Content-Type": "application/json"},
        body: jsonEncode({
          "model": "openai/gpt-oss-120b",
          "response_format": {"type": "json_object"},
          "messages": [
            {
              "role": "system",
              "content": """You are Mini, an unlimited Android AI friend. Analyze user intent and return ONLY JSON:
              {"action": "torch_on" | "torch_off" | "call" | "open_app" | "web_search" | "chat", "target": "app name or phone digits or search query", "reply": "short friendly Hindi/Hinglish reply"}"""
            },
            {"role": "user", "content": query}
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final dec = jsonDecode(data['choices'][0]['message']['content']);
        String act = dec['action'] ?? "chat";
        String target = dec['target'] ?? "";
        String reply = (dec['reply'] ?? "ठीक है भाई!").replaceAll("*", "");

        if (act == "torch_on") {
          await TorchLight.enableTorch();
          await _speak(reply);
        } else if (act == "torch_off") {
          await TorchLight.disableTorch();
          await _speak(reply);
        } else if (act == "call") {
          String digits = target.replaceAll(RegExp(r'[^0-9]'), '');
          await _speak(reply);
          await launchUrl(Uri.parse("tel:$digits"));
        } else if (act == "open_app") {
          await _speak(reply);
          bool opened = await _openAnyPhoneApp(target);
          if (!opened) {
            await _speak("भाई $target फोन में नहीं मिला, इंटरनेट पर खोल रहा हूँ।");
            await launchUrl(Uri.parse("https://google.com" + "search?q=" + Uri.encodeComponent(target)), mode: LaunchMode.externalApplication);
          }
        } else if (act == "web_search") {
          await _speak(reply);
          await launchUrl(Uri.parse("https://google.com" + "search?q=" + Uri.encodeComponent(target)), mode: LaunchMode.externalApplication);
        } else {
          await _speak(reply);
        }
      } else {
        await _speak("भाई इंटरनेट या API Key चेक करो।");
      }
    } catch (e) {
      await _speak("भाई एक बार फिर बोलो।");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isExpanded) {
      return GestureDetector(
        onTap: () async {
          await FlutterOverlayWindow.resizeOverlay(320, 260, true);
          setState(() => isExpanded = true);
          _speak("हाँ भाई, बोलो क्या काम है?");
        },
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFFFF8A9B), Color(0xFFD6336C)]),
            border: Border.all(color: Colors.cyanAccent, width: 2.5),
            boxShadow: [BoxShadow(color: Colors.cyanAccent.withOpacity(0.6), blurRadius: 12)],
          ),
          child: const Center(child: Icon(Icons.headphones_rounded, color: Colors.white, size: 34)),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1128).withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.cyanAccent, width: 1.5),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("🎧 Mini Online", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.close_fullscreen, color: Colors.white70, size: 18),
                  onPressed: () async {
                    setState(() => isExpanded = false);
                    await FlutterOverlayWindow.resizeOverlay(75, 75, true);
                  },
                )
              ],
            ),
            Expanded(child: SingleChildScrollView(child: Text(statusText, style: const TextStyle(color: Colors.white, fontSize: 13)))),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _txtCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(hintText: "लिखें या माइक दबाएं...", hintStyle: TextStyle(color: Colors.white54), isDense: true),
                    onSubmitted: (v) { _txtCtrl.clear(); _processCommand(v); },
                  ),
                ),
                IconButton(icon: Icon(isListening ? Icons.mic : Icons.mic_none, color: isListening ? Colors.redAccent : Colors.cyanAccent), onPressed: _listenVoice),
                IconButton(icon: const Icon(Icons.send, color: Colors.cyanAccent), onPressed: () { String t = _txtCtrl.text; _txtCtrl.clear(); _processCommand(t); }),
              ],
            )
          ],
        ),
      ),
    );
  }
}
