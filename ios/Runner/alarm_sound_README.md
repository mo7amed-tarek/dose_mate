# alarm_sound.caf — ملاحظة مهمة

## لماذا هذا الملف مهم
iOS يحتاج ملف صوت بصيغة `.caf` أو `.aiff` مدته أقل من 30 ثانية
للاستخدام في الـ Local Notifications كصوت تنبيه.

## كيفية إنشاء الملف

### الطريقة 1: استخدام afconvert (Mac)
```bash
# حوّل أي ملف MP3/WAV لـ .caf
afconvert -f caff -d LEI16@44100 alarm_sound.mp3 alarm_sound.caf
```

### الطريقة 2: تحميل ملف جاهز
يمكن استخدام أي ملف `.caf` أو `.aiff` جاهز من مصادر مجانية
مثل: https://freesound.org

### مكان وضع الملف
```
ios/
  Runner/
    alarm_sound.caf  ← ضع الملف هنا
```

### إضافة الملف لـ Xcode
1. افتح `ios/Runner.xcworkspace` في Xcode
2. اسحب ملف `alarm_sound.caf` لمجلد `Runner` في الـ Project Navigator
3. تأكد من تحديد "Copy items if needed" و "Add to targets: Runner"

## ملاحظة
- لو الملف مش موجود، iOS هيستخدم الـ default notification sound تلقائياً
- الـ AppDelegate مكوّد بـ fallback تلقائي لو الملف مش موجود
