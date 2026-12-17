# نشر Nexa AI على Render

1. افتح Render وأنشئ Blueprint جديداً.
2. اربط المستودع GitHub: mohamedaminemazari09-boop/Nexa-AI.
3. راجع إنشاء خدمة API وقاعدة PostgreSQL ثم وافق.
4. في إعدادات الخدمة أضف AI_API_KEY وAI_MODEL من مزود الذكاء الاصطناعي الذي تختاره. لا تضع هذه القيم في GitHub أو المحادثة.
5. بعد النشر افتح رابط الخدمة ثم /api/health. يجب أن تظهر status healthy وdatabase connected.
6. انسخ رابط HTTPS لاستخدامه لاحقاً في GitHub Actions باسم NEXAAI_API_URL.

لا يوجد رابط عام قبل إنشاء الخدمات داخل حساب Render. قد تتوقف الخدمة المجانية عند الخمول. يلزم التحقق من health قبل تجربة تسجيل الدخول.
