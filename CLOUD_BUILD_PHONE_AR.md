# بناء Nexa AI APK من الهاتف

يتم البناء على GitHub Actions وليس داخل الهاتف.

قبل البناء يجب نشر الخادم وإعداد PostgreSQL ومفتاح مزود الذكاء الاصطناعي، ثم التأكد من عمل رابط HTTPS الخاص بـ /api/health.

1. في GitHub افتح Settings ثم Secrets and variables ثم Actions ثم Variables.
2. أضف متغيراً باسم NEXAAI_API_URL وقيمته رابط HTTPS الحقيقي لخدمة Nexa AI.
3. افتح Actions ثم Build Nexa AI Android APK ثم Run workflow.
4. بعد نجاح العملية افتح Artifact باسم Nexa-AI-android-release ونزّله.

هذا الإجراء لا ينشر الخادم ولا ينشئ مفاتيح API تلقائياً.
