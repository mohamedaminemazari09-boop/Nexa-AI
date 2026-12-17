import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import '../../services/api_client.dart';
import '../memory/memory_screen.dart';
import '../auth/auth_screen.dart';
import '../sense/nexa_sense_screen.dart';
import '../family/family_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final storage = const FlutterSecureStorage();
  final input = TextEditingController();
  final picker = ImagePicker();
  final speech = stt.SpeechToText();
  final tts = FlutterTts();
  bool speechReady = false, listening = false;
  final messages = <Map<String, dynamic>>[];
  int? conversationId;
  bool busy = false, loading = true;
  String? error;
  XFile? selectedImage;
  PlatformFile? selectedFile;

  @override
  void initState() { super.initState(); _restoreLatestConversation(); }

  Future<void> toggleListening() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }
    try {
      speechReady = await speech.initialize(
        onStatus: (status) { if (mounted) setState(() => listening = speech.isListening); },
        onError: (error) { if (mounted) setState(() { listening = false; this.error = 'تعذر التعرف على الصوت: ${error.errorMsg}'; }); },
      );
      if (!speechReady) {
        if (mounted) setState(() => error = 'التعرف على الصوت غير متاح. تحقق من إذن الميكروفون وخدمة الصوت في الهاتف.');
        return;
      }
      await speech.listen(onResult: (result) {
        if (!mounted) return;
        setState(() {
          input.text = result.recognizedWords;
          input.selection = TextSelection.collapsed(offset: input.text.length);
          listening = speech.isListening;
        });
      });
      if (mounted) setState(() { listening = speech.isListening; error = null; });
    } catch (e) {
      if (mounted) setState(() { listening = false; error = 'تعذر تشغيل الميكروفون: $e'; });
    }
  }

  Future<void> speakMessage(String value) async {
    try {
      await tts.stop();
      await tts.speak(value);
    } catch (e) {
      if (mounted) setState(() => error = 'تعذر تشغيل القراءة الصوتية: $e');
    }
  }
  Future<String> _token() async => (await storage.read(key: 'access_token')) ?? '';

  Future<void> _restoreLatestConversation() async {
    try {
      final token = await _token();
      final conversations = await ApiClient.getList('/api/conversations', token);
      if (conversations.isNotEmpty) {
        final latest = Map<String, dynamic>.from(conversations.first as Map);
        conversationId = latest['id'] as int;
        final history = await ApiClient.getList('/api/conversations/$conversationId/messages', token);
        if (mounted) setState(() => messages
          ..clear()
          ..addAll(history.map((item) => Map<String, dynamic>.from(item as Map))));
      }
    } catch (e) {
      if (mounted) setState(() => error = 'تعذر تحميل المحادثة السابقة: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _ensureConversation(String token) async {
    if (conversationId != null) return;
    final response = await http.post(
      Uri.parse('${ApiClient.baseUrl}/api/conversations'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 201) throw Exception('تعذر إنشاء محادثة (${response.statusCode})');
    conversationId = (jsonDecode(response.body) as Map<String, dynamic>)['id'] as int;
  }

  Future<void> chooseImage() async {
    if (busy) return;
    try {
      final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75, maxWidth: 1600);
      if (file != null && mounted) setState(() => selectedImage = file);
    } catch (e) {
      if (mounted) setState(() => error = 'تعذر اختيار الصورة: $e');
    }
  }

  Future<void> chooseFile() async {
    if (busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['txt','md','csv','json','xml','pdf','docx','xlsx'], withData: true);
      if (result != null && result.files.isNotEmpty && mounted) {
        final file = result.files.single;
        if (file.size > 5 * 1024 * 1024) { setState(() => error = 'حجم الملف يجب ألا يتجاوز 5 ميغابايت.'); return; }
        if (file.bytes == null) { setState(() => error = 'تعذرت قراءة الملف من الهاتف.'); return; }
        setState(() => selectedFile = file);
      }
    } catch (e) { if (mounted) setState(() => error = 'تعذر اختيار الملف: $e'); }
  }

  Future<void> send() async {
    final content = input.text.trim().isEmpty ? (selectedImage != null ? 'حلّل هذه الصورة واشرح ما يظهر فيها.' : 'اقرأ الملف المرفق واشرح محتواه.') : input.text.trim();
    if ((input.text.trim().isEmpty && selectedImage == null && selectedFile == null) || busy) return;
    final imageToSend = selectedImage;
    final fileToSend = selectedFile;
    setState(() {
      busy = true; error = null;
      messages.add({'role': 'user', 'content': content + (imageToSend != null ? ' 📷' : '')});
      selectedImage = null;
      selectedFile = null;
    });
    input.clear();
    try {
      final token = await _token();
      await _ensureConversation(token);
      String? imageDataUrl;
      if (imageToSend != null) {
        final bytes = await File(imageToSend.path).readAsBytes();
        final extension = imageToSend.name.toLowerCase().split('.').last;
        final mime = extension == 'png' ? 'image/png' : (extension == 'webp' ? 'image/webp' : 'image/jpeg');
        imageDataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      }
      final fileDataUrl = fileToSend == null ? null : 'data:application/octet-stream;base64,${base64Encode(fileToSend.bytes!)}';
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/api/conversations/$conversationId/messages'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'content': content, if (imageDataUrl != null) 'image_data_url': imageDataUrl, if (fileDataUrl != null) 'file_data_url': fileDataUrl, if (fileToSend != null) 'file_name': fileToSend.name}),
      ).timeout(const Duration(seconds: 70));
      if (response.statusCode != 200) {
        dynamic detail;
        try { detail = (jsonDecode(response.body) as Map)['detail']; } catch (_) {}
        throw Exception(detail ?? 'فشل إرسال الرسالة (${response.statusCode})');
      }
      final items = jsonDecode(response.body) as List<dynamic>;
      if (mounted) setState(() {
        messages.removeWhere((m) => m['role'] == 'user' && (m['content'] == content || m['content'] == content + ' 📷'));
        messages.addAll(items.cast<Map<String, dynamic>>());
      });
    } catch (e) {
      if (mounted) setState(() {
        messages.removeWhere((m) => m['role'] == 'user' && (m['content'] == content || m['content'] == content + ' 📷'));
        error = 'تعذر إرسال الرسالة: $e';
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { speech.stop(); tts.stop(); input.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nexa AI'), actions: [
      IconButton(tooltip: 'محادثة جديدة', icon: const Icon(Icons.add_comment_outlined),
        onPressed: busy ? null : () => setState(() {
          conversationId = null; messages.clear(); error = null; selectedImage = null; selectedFile = null;
        })),
      IconButton(tooltip: 'الإحساس الذكي', icon: const Icon(Icons.sensors_rounded),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NexaSenseScreen()))),
      IconButton(tooltip: 'شجرة العائلة', icon: const Icon(Icons.account_tree_outlined),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FamilyScreen()))),
      IconButton(tooltip: 'الذاكرة', icon: const Icon(Icons.psychology_alt_outlined),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MemoryScreen()))),
      IconButton(tooltip: 'تسجيل الخروج', icon: const Icon(Icons.logout),
        onPressed: () async {
          await storage.delete(key: 'access_token');
          if (!mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AuthScreen()), (route) => false);
        }),
    ]),
    body: Column(children: [
      Expanded(child: loading
        ? const Center(child: CircularProgressIndicator())
        : messages.isEmpty
          ? const Center(child: Text('مرحباً بك في Nexa AI\nاكتب رسالة أو أرفق صورة أو ملفاً للبدء', textAlign: TextAlign.center))
          : ListView.builder(
              padding: const EdgeInsets.all(16), itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final isUser = message['role'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 340),
                    decoration: BoxDecoration(
                      color: isUser ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SelectableText('${message['content']}'),
                      if (!isUser) Align(alignment: AlignmentDirectional.centerEnd,
                        child: IconButton(tooltip: 'استمع إلى الرد', visualDensity: VisualDensity.compact,
                          onPressed: () => speakMessage(message['content']?.toString() ?? ''),
                          icon: const Icon(Icons.volume_up_outlined, size: 20))),
                    ]),
                  ),
                );
              })),
      if (selectedFile != null) Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [const Icon(Icons.attach_file), Expanded(child: Text(selectedFile!.name, maxLines: 1, overflow: TextOverflow.ellipsis)), IconButton(onPressed: () => setState(() => selectedFile = null), icon: const Icon(Icons.close))]),
      ),
      if (selectedImage != null) Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          const Icon(Icons.image_outlined),
          Expanded(child: Text(selectedImage!.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
          IconButton(onPressed: () => setState(() => selectedImage = null), icon: const Icon(Icons.close)),
        ]),
      ),
      if (error != null) Padding(padding: const EdgeInsets.all(8),
        child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      if (busy) const LinearProgressIndicator(),
      SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        child: Row(children: [
          IconButton(tooltip: 'إرفاق ملف', onPressed: busy || loading ? null : chooseFile, icon: const Icon(Icons.attach_file)),
          IconButton(tooltip: listening ? 'إيقاف الاستماع' : 'تحدث',
            onPressed: busy || loading ? null : toggleListening,
            color: listening ? Theme.of(context).colorScheme.error : null,
            icon: Icon(listening ? Icons.mic : Icons.mic_none)),
          IconButton(tooltip: 'إرفاق صورة', onPressed: busy || loading ? null : chooseImage,
            icon: const Icon(Icons.image_outlined)),
          Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5,
            onSubmitted: (_) => send(),
            decoration: const InputDecoration(hintText: 'اكتب رسالتك…', border: OutlineInputBorder()))),
          const SizedBox(width: 6),
          IconButton.filled(onPressed: busy || loading ? null : send, icon: const Icon(Icons.send)),
        ]),
      )),
    ]),
  );
}
