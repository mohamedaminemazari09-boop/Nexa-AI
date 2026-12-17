import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../services/api_client.dart';
import '../memory/memory_screen.dart';
import '../auth/auth_screen.dart';
import '../sense/nexa_sense_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final storage = const FlutterSecureStorage();
  final input = TextEditingController();
  final messages = <Map<String, dynamic>>[];
  int? conversationId;
  bool busy = false, loading = true;
  String? error;

  @override
  void initState() { super.initState(); _restoreLatestConversation(); }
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

  Future<void> send() async {
    final content = input.text.trim();
    if (content.isEmpty || busy) return;
    setState(() {
      busy = true; error = null;
      messages.add({'role': 'user', 'content': content});
    });
    input.clear();
    try {
      final token = await _token();
      await _ensureConversation(token);
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/api/conversations/$conversationId/messages'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'content': content}),
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode != 200) {
        dynamic detail;
        try { detail = (jsonDecode(response.body) as Map)['detail']; } catch (_) {}
        throw Exception(detail ?? 'فشل إرسال الرسالة (${response.statusCode})');
      }
      final items = jsonDecode(response.body) as List<dynamic>;
      if (mounted) setState(() {
        messages.removeWhere((m) => m['role'] == 'user' && m['content'] == content);
        messages.addAll(items.cast<Map<String, dynamic>>());
      });
    } catch (e) {
      if (mounted) setState(() {
        messages.removeWhere((m) => m['role'] == 'user' && m['content'] == content);
        error = 'تعذر إرسال الرسالة: $e';
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { input.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nexa AI'), actions: [
      IconButton(tooltip: 'محادثة جديدة', icon: const Icon(Icons.add_comment_outlined),
        onPressed: busy ? null : () => setState(() {
          conversationId = null; messages.clear(); error = null;
        })),
      IconButton(tooltip: 'الإحساس الذكي', icon: const Icon(Icons.sensors_rounded),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NexaSenseScreen()))),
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
          ? const Center(child: Text('مرحباً بك في Nexa AI\nابدأ محادثة جديدة', textAlign: TextAlign.center))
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
                    child: SelectableText('${message['content']}'),
                  ),
                );
              })),
      if (error != null) Padding(padding: const EdgeInsets.all(8),
        child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      if (busy) const LinearProgressIndicator(),
      SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(children: [
          Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5,
            onSubmitted: (_) => send(),
            decoration: const InputDecoration(hintText: 'اكتب رسالتك…', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: busy || loading ? null : send, icon: const Icon(Icons.send)),
        ]),
      )),
    ]),
  );
}
