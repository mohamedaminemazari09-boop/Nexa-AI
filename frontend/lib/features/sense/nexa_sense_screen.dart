import 'package:flutter/material.dart';
import '../../services/nexa_sense_service.dart';

class NexaSenseScreen extends StatefulWidget {
  const NexaSenseScreen({super.key});
  @override
  State<NexaSenseScreen> createState() => _NexaSenseScreenState();
}

class _NexaSenseScreenState extends State<NexaSenseScreen> {
  final sense = NexaSenseService.instance;
  bool busy = false;
  int samples = 0;
  double? score;
  String message = 'ابدأ بتسجيل عينات تدريبية أثناء إمساكك بالهاتف بشكل طبيعي.';

  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    final count = await sense.sampleCount();
    if (mounted) setState(() => samples = count);
  }

  Future<void> _capture({required bool training}) async {
    if (busy) return;
    setState(() {
      busy = true;
      score = null;
      message = training
          ? 'جارٍ جمع عينة التدريب… أمسك الهاتف بشكل طبيعي.'
          : 'جارٍ تحليل نمط الحركة… أمسك الهاتف بشكل طبيعي.';
    });
    try {
      await sense.startCapture();
      await Future.delayed(const Duration(seconds: 8));
      final features = await sense.stopCapture();
      if (!mounted) return;
      if (features == null) {
        setState(() => message = 'لم تصل بيانات حساسات كافية. أعد المحاولة مع إبقاء الهاتف مفتوحاً.');
        return;
      }
      if (training) {
        final count = await sense.saveTrainingSample(features);
        if (mounted) setState(() {
          samples = count;
          message = 'تم حفظ عينة التدريب محلياً على هذا الجهاز.';
        });
      } else {
        final result = await sense.compare(features);
        if (mounted) setState(() {
          score = result;
          message = result == null
              ? 'لا توجد عينات تدريب بعد. سجّل عينة أولاً.'
              : 'هذه مقارنة تقريبية لنمط حركة الهاتف، وليست تحققاً من هوية الشخص.';
        });
      }
    } catch (_) {
      await sense.dispose();
      if (mounted) setState(() => message = 'تعذر قراءة الحساسات على هذا الجهاز.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _clear() async {
    await sense.clearTraining();
    if (!mounted) return;
    setState(() {
      samples = 0;
      score = null;
      message = 'تم حذف عينات التدريب المحلية.';
    });
  }

  @override
  void dispose() {
    sense.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nexa Sense — الإحساس الذكي')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.sensors_rounded, size: 58),
        const SizedBox(height: 12),
        const Text('التعلّم الحسي التكيّفي',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('يتعلم التطبيق خصائص حركة الهاتف واتجاهه من حساسي التسارع والدوران.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 24),
        Card(child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            const Text('عينات التدريب المحفوظة'),
            const SizedBox(height: 6),
            Text('$samples', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
            const Text('محلياً على هذا الجهاز'),
          ]),
        )),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : () => _capture(training: true),
          icon: const Icon(Icons.school_outlined),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Text('تسجيل عينة تدريب (8 ثوانٍ)'),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy || samples == 0 ? null : () => _capture(training: false),
          icon: const Icon(Icons.compare_arrows),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Text('اختبار ومقارنة النمط (8 ثوانٍ)'),
          ),
        ),
        if (busy) ...[
          const SizedBox(height: 18),
          const LinearProgressIndicator(),
        ],
        if (score != null) ...[
          const SizedBox(height: 18),
          Text('درجة التشابه التقريبية: ${score!.toStringAsFixed(1)}%',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ],
        const SizedBox(height: 16),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 18),
        const Divider(),
        const Text(
          'مهم: الحساسات تقيس حركة الهاتف واتجاهه، ولا تستطيع معرفة من يمسكه بشكل موثوق. قد تتغير النتيجة عند تبديل اليد أو وضعية الهاتف. لا تستخدم هذه النتيجة وحدها لفتح حساب المؤسس أو حماية الحساب.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, height: 1.6),
        ),
        const SizedBox(height: 14),
        TextButton.icon(
          onPressed: busy || samples == 0 ? null : _clear,
          icon: const Icon(Icons.delete_outline),
          label: const Text('حذف بيانات التدريب'),
        ),
      ],
    ),
  );
}
