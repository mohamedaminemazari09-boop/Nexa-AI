import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../services/api_client.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});
  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final _storage = const FlutterSecureStorage();
  List<Map<String, dynamic>> _members = [];
  bool _loading = true;
  String? _error;

  Future<String> get _token async => (await _storage.read(key: 'access_token')) ?? '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final data = await ApiClient.getList('/api/family-members', await _token);
      if (mounted) setState(() {
        _members = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر تحميل شجرة العائلة: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addMember() async {
    final name = TextEditingController();
    final relation = TextEditingController();
    final age = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إضافة فرد من العائلة'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: name, decoration: const InputDecoration(labelText: 'الاسم'), validator: (v) => (v == null || v.trim().isEmpty) ? 'اكتب الاسم' : null),
            TextFormField(controller: relation, decoration: const InputDecoration(labelText: 'صلة القرابة بك'), validator: (v) => (v == null || v.trim().isEmpty) ? 'اكتب صلة القرابة' : null),
            TextFormField(controller: age, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمر (اختياري)')),
          ])),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(dialogContext, true);
          }, child: const Text('إضافة')),
        ],
      ),
    );
    if (ok != true) { name.dispose(); relation.dispose(); age.dispose(); return; }
    try {
      final years = int.tryParse(age.text.trim());
      await ApiClient.postAuthenticated('/api/family-members', await _token, {
        'name': name.text.trim(),
        'relationship_to_owner': relation.text.trim(),
        if (age.text.trim().isNotEmpty) 'age_years': years,
      });
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذرت إضافة الفرد: $e');
    } finally {
      name.dispose(); relation.dispose(); age.dispose();
    }
  }

  Future<void> _deleteMember(Map<String, dynamic> member) async {
    final id = member['id'];
    try {
      await ApiClient.deleteAuthenticated('/api/family-members/$id', await _token);
      if (mounted) setState(() => _members.removeWhere((m) => m['id'] == id));
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر حذف الفرد: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('شجرة العائلة')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _addMember,
      icon: const Icon(Icons.person_add_alt_1),
      label: const Text('إضافة فرد'),
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : RefreshIndicator(
          onRefresh: _load,
          child: _error != null && _members.isEmpty
            ? ListView(children: [const SizedBox(height: 100), Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center)))])
            : _members.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 90),
                  Icon(Icons.account_tree_outlined, size: 64),
                  SizedBox(height: 16),
                  Center(child: Text('لم تُضف أفراد العائلة بعد.')),
                  SizedBox(height: 8),
                  Center(child: Text('أضف كل شخص مع صلة القرابة والعمر الاختياري.')),
                ])
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: _members.length,
                  itemBuilder: (context, index) {
                    final m = _members[index];
                    return Card(child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                      title: Text(m['name']?.toString() ?? ''),
                      subtitle: Text('${m['relationship_to_owner'] ?? ''}${m['age_years'] == null ? '' : ' • ${m['age_years']} سنة'}'),
                      trailing: IconButton(
                        tooltip: 'حذف',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteMember(m),
                      ),
                    ));
                  },
                ),
        ),
  );
}
