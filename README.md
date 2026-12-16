# روزیاد — نسخه اولیه iOS

پروژه مستقل SwiftUI برای iPhone با حداقل iOS 16، فارسی و راست‌به‌چپ، ظاهر روشن ثابت و جهت عمودی. شناسه پیشنهادی `ir.tavalodyad.app` تا تأیید مالکیت و ثبت شناسه iOS نهایی نیست.

## امکانات پیاده‌سازی اولیه
- ثبت/ویرایش/حذف مناسبت، تقویم شمسی، شمارش روز، فیلتر نام، دسته‌بندی و مناسبت‌های دلخواه و تمام سالگردها.
- ذخیره JSON محلی با نوشتن اتمیک و توقف ذخیره‌سازی در صورت خرابی فایل موجود؛ پشتیبان‌گیری سازگار با قالب JSON اندروید، بازیابی افزایشی یا جایگزینی با تأیید.
- قالب‌های پیام، ویرایش، کپی و ارسال با Share Sheet سیستم؛ یادآوری محلی با درخواست اجازه و تنظیم روز/ساعت.
- یادآوری‌ها در حد نزدیک‌ترین ۶۰ اعلان برای بازه تا دو سال آینده برنامه‌ریزی و هنگام ورود به برنامه تازه می‌شوند؛ اجرای بلندمدت بدون باز کردن برنامه تضمین نشده است.
- آفلاین، بدون تبلیغات، بدون تغییر در مخزن Android.

## ساخت روی GitHub Actions
مخزن خصوصی `Roozyad-iOS` را ایجاد کنید و محتویات این پوشه (از جمله `.github`) را به شاخه `main` بفرستید. Workflow `iOS CI` به‌طور خودکار یا از طریق Run workflow اجرا می‌شود. در macOS از XcodeGen و Xcode استفاده می‌کند و دو خروجی unsigned برای simulator و device می‌سازد. در صورت ساخت محلی روی Mac: `brew install xcodegen` و `xcodegen generate`، سپس پروژه Xcode را باز کنید.

## تست و انتشار
- تست منطق Swift/Foundation روی Linux اجرا شده است: `swiftc Roozyad/Models.swift Tests/main.swift -o /tmp/roozyad-tests && /tmp/roozyad-tests`.
- رابط SwiftUI و اعلان‌ها هنوز در Xcode، Simulator و دستگاه واقعی کامپایل/تست نشده‌اند.
- IPA بدون امضا مستقیماً نصب نمی‌شود؛ پذیرفته شدن آن برای امضای سیبچه و روش/هزینه انتشار باید از خود سیبچه تأیید شود. قبل از انتشار تنظیمات signing و bundle identifier، آیکون اصلی با کیفیت ۱۰۲۴، لینک فروشگاه و بررسی UI/اعلان/بازیابی الزامی است. کلید یا رمز شخصی در مخزن قرار ندهید.
- لینک دانلود، اشتراک‌گذاری خود اپ و بررسی نسخه جدید از فروشگاه iOS پس از تعیین سازوکار سیبچه پیاده‌سازی می‌شوند؛ این قابلیت‌ها در نسخه اولیه فعال نیستند.

## Sibche update checks
The app opens `sibche://applications/350132` for the store and shares this same deep link. When Sibche is unavailable it opens the Sibche homepage. The app checks `store/ios-version.json` over HTTPS on launch/foreground; it compares version components numerically, does not block offline usage, and does not prompt again for the same version during the same app process unless a manual check is requested. Update the JSON only **after** a release is available to users in Sibche, not when CI builds it. This repository's raw file must remain publicly reachable, or migrate the manifest to a stable public HTTPS host and change StoreLinks.manifest before shipping. The initial manifest version is 1.0.0; it is not confirmation of store approval.


## Brand assets and iOS app icon
The approved Android/store icon is kept unchanged as `BrandAssets/roozyad-icon-source.png`. On macOS, `swift scripts/prepare_app_icon.swift` creates an opaque 1024×1024 AppIcon image (the system applies the iOS rounded mask). The Xcode asset catalog also contains vector illustrations converted from the Android project's original VectorDrawable assets: calendar, letter, add, settings, first-memory and no-results. These are used in the SwiftUI banners, add form and empty states. The iOS app version is 1.0.2 (build 3).

The icon-preparation script uses the macOS CoreGraphics/ImageIO frameworks and writes an opaque PNG into the AppIcon asset set before Xcode builds.
