# 🛒 Wholesale Manager — Flutter App

A complete wholesale business management application for Android & iOS, built with Flutter and Firebase.

---

## 📱 Features

| Module | Features |
|--------|----------|
| **Dashboard** | Today's sales, outstanding, collection, charts |
| **Customers** | Add/edit/delete shops, balance tracking |
| **Products** | Dynamic product catalog, pricing |
| **Sales Entry** | Quick billing with cart, discount support |
| **Payments** | Cash/UPI/Bank transfer recording |
| **Reports** | Daily/Weekly/Monthly/Yearly — PDF & Excel export |
| **Stock** | Inventory management, low-stock alerts |
| **Reminders** | SMS & WhatsApp payment reminders (one tap) |
| **Security** | PIN lock, Fingerprint/Face ID |
| **Backup** | Cloud backup, export/restore |

---

## 🚀 Setup Instructions

### Prerequisites
- Flutter SDK 3.0+ → https://flutter.dev/docs/get-started/install
- Dart SDK 3.0+
- Android Studio or VS Code with Flutter plugin
- Firebase account → https://console.firebase.google.com
- Node.js (for FlutterFire CLI)

---

### Step 1: Clone / Open the Project

```bash
cd wholesale_app
flutter pub get
```

---

### Step 2: Create Firebase Project

1. Go to https://console.firebase.google.com
2. Click **"Add project"** → Name it `wholesale-manager`
3. Disable Google Analytics (optional)
4. Click **Create project**

---

### Step 3: Enable Firebase Services

In your Firebase project:

**Authentication:**
- Sidebar → Authentication → Get started
- Sign-in method → Email/Password → Enable → Save

**Firestore Database:**
- Sidebar → Firestore Database → Create database
- Select **Production mode**
- Choose region (asia-south1 for India)

**Firebase Storage:**
- Sidebar → Storage → Get started

**Cloud Messaging:**
- Already enabled by default

---

### Step 4: Configure Firebase in Flutter

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure (run from project root)
flutterfire configure
```

Select your `wholesale-manager` project, choose Android + iOS.
This will generate `lib/firebase_options.dart` automatically.

---

### Step 5: Upload Firestore Security Rules

In Firebase Console → Firestore → Rules tab, paste contents from `firestore.rules`.

---

### Step 6: Seed Default Products (optional)

In Firebase Console → Firestore → Add collection `products`, add these documents:

```json
// Document 1
{
  "name": "Eggs",
  "unitType": "Piece",
  "purchasePrice": 6.0,
  "sellingPrice": 6.50,
  "stockQuantity": 1000,
  "lowStockThreshold": 100,
  "isActive": true,
  "createdAt": [current timestamp],
  "updatedAt": [current timestamp]
}

// Document 2
{
  "name": "Rusks",
  "unitType": "Packet",
  "purchasePrice": 38,
  "sellingPrice": 45,
  "stockQuantity": 200,
  "lowStockThreshold": 20,
  "isActive": true
}

// Document 3
{
  "name": "Appalams",
  "unitType": "Packet",
  "purchasePrice": 30,
  "sellingPrice": 38,
  "stockQuantity": 150,
  "lowStockThreshold": 15,
  "isActive": true
}
```

---

### Step 7: Android Configuration

In `android/app/build.gradle`:
```gradle
android {
    compileSdkVersion 34
    defaultConfig {
        applicationId "com.yourcompany.wholesale_manager"
        minSdkVersion 21
        targetSdkVersion 34
        versionCode 1
        versionName "1.0.0"
    }
}
```

Add to `android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

---

### Step 8: iOS Configuration

In `ios/Runner/Info.plist` — already configured (see file).

In `ios/Podfile`:
```ruby
platform :ios, '13.0'
```

---

### Step 9: Run the App

```bash
# Android
flutter run

# iOS (requires Mac + Xcode)
flutter run --device-id <ios-device-id>

# Release APK
flutter build apk --release

# Release iOS IPA
flutter build ipa --release
```

---

## 📁 Project Structure

```
lib/
├── main.dart                    # App entry point
├── firebase_options.dart        # Firebase config (auto-generated)
├── models/
│   ├── customer.dart
│   ├── product.dart
│   ├── sale.dart
│   └── payment.dart
├── providers/
│   ├── auth_provider.dart
│   ├── customer_provider.dart
│   ├── product_provider.dart
│   ├── sale_provider.dart
│   ├── payment_provider.dart
│   ├── stock_provider.dart
│   └── theme_provider.dart
├── screens/
│   ├── auth/
│   │   ├── splash_screen.dart
│   │   ├── login_screen.dart
│   │   └── pin_screen.dart
│   ├── dashboard/
│   │   └── dashboard_screen.dart
│   ├── customers/
│   │   ├── customer_list_screen.dart
│   │   ├── customer_form_screen.dart
│   │   └── customer_detail_screen.dart
│   ├── products/
│   │   ├── product_list_screen.dart
│   │   └── product_form_screen.dart
│   ├── sales/
│   │   ├── sales_entry_screen.dart
│   │   └── sales_history_screen.dart
│   ├── payments/
│   │   ├── payment_entry_screen.dart
│   │   └── payment_history_screen.dart
│   ├── reports/
│   │   └── reports_screen.dart
│   ├── stock/
│   │   └── stock_screen.dart
│   └── settings/
│       └── settings_screen.dart
├── services/
│   ├── communication_service.dart   # SMS + WhatsApp
│   ├── export_service.dart          # PDF + Excel
│   ├── backup_service.dart          # Backup/restore
│   └── notification_service.dart    # Push notifications
├── widgets/
│   ├── summary_card.dart
│   └── recent_transaction_tile.dart
└── utils/
    ├── app_theme.dart
    └── app_routes.dart
```

---

## 🔥 Firestore Data Structure

```
/customers/{customerId}
  - shopName, ownerName, mobile, area, address
  - totalSales, totalPaid → outstandingBalance (computed)

/products/{productId}
  - name, unitType, purchasePrice, sellingPrice
  - stockQuantity, lowStockThreshold

/sales/{saleId}
  - customerId, customerName, items[], totalAmount, netAmount, saleDate

/payments/{paymentId}
  - customerId, customerName, amount, method, paymentDate

/users/{userId}
  - businessName, phone, pin (hashed)
```

---

## 🛠 Troubleshooting

| Issue | Solution |
|-------|----------|
| Firebase not initializing | Run `flutterfire configure` again |
| SMS not working | Check SEND_SMS permission in Android settings |
| WhatsApp not opening | Ensure WhatsApp is installed on device |
| Build fails | Run `flutter clean && flutter pub get` |
| Firestore permission denied | Check firestore.rules are deployed |

---

## 📞 Support

For technical support, contact your developer or refer to:
- Flutter docs: https://docs.flutter.dev
- Firebase docs: https://firebase.google.com/docs
- FlutterFire: https://firebase.flutter.dev
