
# DoorServe

<p align="left">
  <img src="https://skillicons.dev/icons?i=flutter,dart,firebase" alt="Flutter, Dart, Firebase" />
  &nbsp;
  <img src="https://img.shields.io/badge/Razorpay-0C2451?style=for-the-badge&logo=razorpay&logoColor=white" alt="Razorpay" height="48" />
</p>

**A Flutter-based local service marketplace that connects users with nearby service providers.**

DoorServe lets customers discover and book local services (plumbers, electricians, cleaners, and more) while giving service providers a platform to receive and manage bookings. It is built with Flutter and Firebase, with real-time data, push notifications, and secure online payments.

---

## ✨ Features

- 🔐 **Authentication**: Sign in with email/password or Google (Firebase Auth + Google Sign-In)
- 🔎 **Browse & book services**: Find local service providers and place bookings
- 📍 **Location-aware**: Uses device location and geocoding to find providers nearby
- ⚡ **Real-time data**: Bookings and profiles synced instantly via Cloud Firestore
- 🔔 **Push notifications**: Booking updates delivered through Firebase Cloud Messaging (FCM) and local notifications
- 💳 **Online payments**: Integrated Razorpay checkout
- 📞 **Quick contact**: Call or open maps directly from the app (`url_launcher`)
- 🎞️ **Smooth animations**: Lottie animations for a polished UI
- 📱 **Cross-platform**: Android, iOS, Web, Windows, macOS, and Linux targets

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|------------|
| Framework | [Flutter](https://flutter.dev) (Dart SDK ^3.11.3) |
| State management | [Riverpod](https://riverpod.dev) (`flutter_riverpod`) |
| Authentication | Firebase Auth, Google Sign-In |
| Database | Cloud Firestore |
| Notifications | Firebase Cloud Messaging, `flutter_local_notifications` |
| Payments | Razorpay (`razorpay_flutter`) |
| Location | `geolocator`, `geocoding` |
| UI / Animation | Material Design, `lottie`, `dotlottie_loader` |

---

## 📁 Project Structure

```
DoorServe/
├── android/             # Android platform code
├── ios/                 # iOS platform code
├── web/                 # Web platform code
├── windows/ macos/ linux/
├── assets/animations/   # Lottie animation files
├── lib/                 # Main Dart source code
├── test/                # Tests
├── firebase.json        # Firebase configuration
├── firestore.rules      # Firestore security rules
├── pubspec.yaml         # Dependencies and assets
└── analysis_options.yaml
```
