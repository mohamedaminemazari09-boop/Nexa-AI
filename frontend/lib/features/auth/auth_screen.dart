import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../services/api_client.dart';
import '../chat/chat_screen.dart';
import '../../widgets/nexa_ai_logo.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final storage = const FlutterSecureStorage();
  bool register = false, busy = false, showPassword = false;
  String? error;

  @override
  void initState() { super.initState(); _restoreSession(); }

  Future<void> _restoreSession() async {
    setState(() => busy = true);
    try {
      final token = await storage.read(key: 'access_token');
      if (token == null || token.isEmpty) return;
      await ApiClient.me(token);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ChatScreen()),
      );
    } catch (_) {
      await storage.delete(key: 'access_token');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    final mail = email.text.trim();
    if (!mail.contains('@') || !mail.contains('.')) {
      setState(() => error = 'يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    if (password.text.length < (register ? 10 : 1)) {
      setState(() => error = register
        ? 'كلمة المرور يجب أن تحتوي على 10 أحرف على الأقل.'
        : 'أدخل كلمة المرور.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final result = register
        ? await ApiClient.register(mail, password.text)
        : await ApiClient.login(mail, password.text);
      final token = result['access_token'];
      if (token is! String || token.isEmpty) {
        throw Exception('لم يُرجع الخادم رمز دخول صالحاً.');
      }
      await storage.write(key: 'access_token', value: token);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ChatScreen()),
      );
    } catch (e) {
      if (mounted) setState(() => error =
        'فشل تسجيل الدخول. تحقق من تشغيل الخادم وعنوان API الصحيح.\nالتفاصيل: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const NexaAILogo(size: 82),
          const SizedBox(height: 10),
          const Text('Nexa AI', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('مساحة ذكائك، في مكان واحد', textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 34),
          Text(register ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 22),
          TextField(controller: email, keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'البريد الإلكتروني',
              prefixIcon: Icon(Icons.email_outlined))),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: !showPassword,
            textDirection: TextDirection.ltr,
            onSubmitted: (_) { if (!busy) submit(); },
            decoration: InputDecoration(labelText: 'كلمة المرور',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () => setState(() => showPassword = !showPassword),
                icon: Icon(showPassword ? Icons.visibility_off : Icons.visibility),
              ))),
          if (error != null) ...[
            const SizedBox(height: 14),
            Text(error!, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : submit,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 13),
              child: Text(busy ? 'يرجى الانتظار…' : register ? 'إنشاء الحساب' : 'تسجيل الدخول'))),
          TextButton(onPressed: busy ? null : () => setState(() {
            register = !register; error = null;
          }), child: Text(register ? 'لديك حساب؟ سجّل الدخول' : 'إنشاء حساب جديد')),
          const SizedBox(height: 10),
          const Text('يتطلب تسجيل الدخول تشغيل خادم Nexa AI وإعداد قاعدة البيانات.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.white60, height: 1.6)),
        ]),
      ),
    ))),
  );
}
