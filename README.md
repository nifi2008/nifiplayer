# nifiplayer

موزیک‌پلیر مدرن اندروید که فایل‌های صوتی گوشی را به‌صورت خودکار پیدا و نمایش می‌دهد.

## امکانات
- شناسایی خودکار فایل‌های صوتی گوشی (MediaStore) همراه با کاور آلبوم
- جستجو بر اساس عنوان، خواننده و آلبوم
- پخش، توقف، قبلی و بعدی، نوار پیشرفت قابل کشیدن
- پخش تصادفی (Shuffle) و تکرار (off / all / one)
- نوار پخش کوچک در پایین صفحه‌ی اصلی
- تم روشن و تاریک؛ انتخاب کاربر بین اجراها ذخیره می‌شود
- پیام‌های خطا و حالت‌های خالی (بدون دسترسی، بدون فایل، خطای خواندن)

## ساختار پروژه
```
lib/
├── main.dart                  نقطه‌ی ورود و تنظیم MaterialApp
├── core/
│   ├── app_theme.dart         تم روشن و تاریک (Material 3)
│   ├── format.dart            قالب‌بندی زمان و پاکسازی تگ‌ها
│   └── settings_controller.dart  ذخیره‌ی تم با shared_preferences
├── services/
│   ├── library_service.dart   دسترسی و خواندن فایل‌های صوتی
│   └── player_controller.dart منطق پخش (منبع حقیقت برای آهنگ فعلی)
├── screens/
│   ├── home_screen.dart       کتابخانه، جستجو و فهرست آهنگ‌ها
│   └── player_screen.dart     صفحه‌ی کامل پخش
└── widgets/                   کاور، کارت آهنگ، نوار پخش کوچک، حالت خالی
 test/
└── format_test.dart
```

## اجرا
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## ساخت APK با GitHub Actions
1. این پوشه را در یک ریپوی گیت‌هاب push کن.
2. از تب **Actions** گزینه‌ی `Build nifiplayer APK` را انتخاب کن.
3. روی **Run workflow** بزن.
4. APK نهایی در بخش **Artifacts** همان اجرا قابل دانلود است.

workflow ابتدا تحلیل استاتیک (`flutter analyze`) و تست‌ها را اجرا می‌کند، سپس APK می‌سازد.

## نکته
پوشه‌ی `android/` اگر در ریپو نباشد، workflow آن را خودکار با `flutter create` می‌سازد.
