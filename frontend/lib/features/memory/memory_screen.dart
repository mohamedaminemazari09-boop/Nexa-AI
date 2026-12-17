import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../services/api_client.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});
  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final storage = const FlutterSecureStorage();
  final input = TextEditingController();
  List<dynamic> memories = [];
  bool busy = true;
  String? error;

  Future<String> get token async => (await storage.read(key: 'access_token')) ?? '';

  Future<void> load() async {
    setState(() { busy = true; error = null; });
    try {
      final items = await ApiClient.getList('/api/memories', await token);
      if (mounted) setState(() => memories = items);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> add() async {
    final value = input.text.trim();
    if (value.isEmpty) return;
    setState(() => busy = true);
    try {
      await ApiClient.postAuthenticated('/api/memories', await token, {'content': value});
      input.clear();
      await load();
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); busy = false; });
    }
  }

  Future<void> remove(int id) async {
    try {
      await ApiClient.deleteAuthenticated('/api/memories/$id', await token);
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { input.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ذاكرة Nexa AI')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        const Text('أضف فقط المعلومات التي تريد حفظها. يمكنك حذفها في أي وقت.'),
        const SizedBox(height: 12),
        TextField(controller: input, maxLength: 1000,
          decoration: const InputDecoration(labelText: 'معلومة لحفظها', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity,
          child: FilledButton(onPressed: busy ? null : add, child: const Text('حفظ في الذاكرة'))),
      ])),
      if (error != null) Padding(padding: const EdgeInsets.all(8),
        child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      if (busy) const LinearProgressIndicator(),
      Expanded(child: ListView.builder(itemCount: memories.length, itemBuilder: (context, index) {
        final item = memories[index] as Map<String, dynamic>;
        return ListTile(title: Text(item['content'] as String),
          trailing: IconButton(icon: const Icon(Icons.delete_outline),
            onPressed: () => remove(item['id'] as int)));
      })),
    ]),
  );
}
