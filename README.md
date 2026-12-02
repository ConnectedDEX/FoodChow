<div align="center">

# 🍽️ FoodChow – Flutter Food Ordering App

Browse the menu, customise dishes, manage a basket and place an order.
Dark, food-tinted UI built with Flutter.

![Flutter](https://img.shields.io/badge/Flutter-3.22%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.3%2B-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)

</div>

---

## 📖 About

FoodChow is a Flutter food-ordering app for Android. It loads a live restaurant menu from the FoodChow API, lets you customise dishes with sizes, extras and preferences, keeps a saved cart, and walks you through checkout to an order confirmation. It has light and dark themes and saves favorites on the device. Built with Flutter and Provider as an internship task.

---

## 🎬 Demo video
<table>
  <tr>
    <td width="280" align="center">
      <video src="https://github.com/user-attachments/assets/95185e0a-1b87-4afc-9227-458a6eaf990e" width="260" controls muted></video>
    </td>
    <td valign="top">
      <b>Full ordering walkthrough (about 3 minutes)</b>
      <ul>
        <li>Browse the menu and search or filter dishes</li>
        <li>Customise a dish with size and extras</li>
        <li>Add to the cart and change quantities</li>
        <li>Check out and see the order confirmation</li>
        <li>Check out the favorite section</li>
        <li>Showing the theme settings</li>
      </ul>
    </td>
  </tr>
</table>

---

## 📸 Screenshots

| Home menu | Dish details | Cart |
|:---:|:---:|:---:|
| <img src="screenshots/01-home.png" width="220"> | <img src="screenshots/02-item-detail.png" width="220"> | <img src="screenshots/03-cart.png" width="220"> |

| Checkout | Order confirmation | Favorites |
|:---:|:---:|:---:|
| <img src="screenshots/04-checkout.png" width="220"> | <img src="screenshots/05-order-confirmation.png" width="220"> | <img src="screenshots/06-favorites.png" width="220"> |

---

## 📥 Download the app

Installable Android APK: **[Download the latest APK](../../releases/latest)**

(Copy the APK to your phone, open it and allow "Install from unknown sources" if asked.)

---

## ✨ Features

- Live menu from the FoodChow API, with categories, search and a veg / non-veg filter
- Dish details with sizes, extras, toppings and preferences (rules from the API are enforced)
- Sold-out dishes, sizes and extras are disabled
- Cart with quantity changes; different customisations are separate lines
- Cart is saved and survives an app restart
- Favorites saved on the device
- Checkout and an order confirmation screen (order placement is simulated)
- Light, dark and system themes
- Loading skeletons and friendly error messages

---

## 🚀 Setup

Requires Flutter 3.22+ (Dart 3.3+).

```bash
# 1. Create the Android shell (once)
flutter create --platforms=android foodchow_app
cd foodchow_app

# 2. Copy this repository's lib/, assets/, pubspec.yaml and
#    analysis_options.yaml over the new project

# 3. Allow internet access (release builds need it!)
#    android/app/src/main/AndroidManifest.xml
#    Inside <manifest>, above <application>, add:
#    <uses-permission android:name="android.permission.INTERNET"/>

flutter pub get
flutter run
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

---

## 📦 Packages used

| Package | Purpose |
|---|---|
| `provider` | State management |
| `http` | API calls |
| `shared_preferences` | Saving the cart, favorites and theme |
| `cached_network_image` | Loading and caching dish photos |
| `shimmer` | Loading skeletons |
| `google_fonts` | Anton and DM Sans fonts |

---

## 🗂️ Project structure

```
lib/
  core/       constants, theme, JSON helpers, formatters, image colours
  models/     menu, extras and cart models
  services/   API service, cart storage
  providers/  menu, cart, favorites, theme state
  screens/    home, item detail, cart, checkout, confirmation, settings
  widgets/    food card, option groups, nav bar and other reusable UI
```

---

## 🧠 Business rules implemented

- The API's `data` field is JSON inside JSON and is decoded in two steps. Success is judged from the data itself, not from `message` (the API says "No any records found!" even when it returns a full menu).
- Price: sized dishes use the selected size's price; otherwise `Price` / `basePrice`.
- Extras: maximum picks enforced; mandatory groups need at least one pick; groups with a maximum of 1 behave like radio buttons.
- Item total = (item price + extras) × quantity. Cart total = sum of item totals.
- Extras are loaded from the second API only for dishes that need them, and cached.

---

## ⚠️ Known limitation: dish photos

The menu API returns only image **file names** (for example `item20261116145744.jpg`), not full addresses, and the image folder is not documented. The app tries the folders listed in `ApiConstants.imageBases` (`lib/core/constants.dart`) and remembers the one that works. In testing, none of the folders tried served these files, so the real folder is still unknown. Only 22 of the 60 dishes have a photo name in the data. When no photo loads, the app shows a bundled illustration, so it never shows a broken image.

To fix it once the folder is known, add it to `imageBases`.

---

## 🔒 Note on the server certificate

The FoodChow server does not send its full HTTPS certificate chain, so some phones reject it with `CERTIFICATE_VERIFY_FAILED` even though Chrome accepts it. The app therefore trusts certificates only for FoodChow's own host names (see `lib/main.dart`); every other site is still fully verified.

---

## 👤 Author

**Chandan** – [GitHub](https://github.com/ConnectedDEX) · [LinkedIn](https://www.linkedin.com/in/chandan-mondal-/)
