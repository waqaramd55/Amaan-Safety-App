<p align="center"><img src="assets/images/logo.png" width="110" alt="Amaan logo"></p>

# Amaan: Personal Safety App

Amaan is a Flutter app that sends an emergency alert when you shake your phone, say a chosen phrase or press a button. It texts and emails your trusted contacts with a link to your location.

<p>
  <img src="docs/images/home.png" width="31%" alt="Home screen with protection status, emergency services and the manual alert button">
  <img src="docs/images/safety-setup.png" width="31%" alt="Setup screen for emergency contacts and the voice keyword">
  <img src="docs/images/email-setup.png" width="31%" alt="Setup screen for the email account that sends alerts">
</p>

*Contact details in the screenshots are samples.*

## Features

- **Three ways to trigger an alert:** shake the phone, say your keyword ("help me" by default), or tap **Trigger Manual Alert**.
- **Works in the background:** shake and voice detection stay on when you leave the app or lock the phone. A notification shows that protection is on.
- **Countdown:** 5 seconds in the app, or 10 seconds in the background. Cancel it in the app or from the notification.
- **SMS and email alerts:** sent to your emergency contacts with a Google Maps link to your location.
- **Alarm and recording:** a loud alarm plays, and an audio recording is saved on the phone.
- **Emergency services:** shortcuts to the dialer for police, ambulance, women protection and cyber crime.
- **Sign-in:** email and password or Google, through Firebase.

## How an alert works

```mermaid
flowchart TD
    A[Shake] --> D[Countdown]
    B[Voice keyword] --> D
    C[Manual button] --> D
    D -->|Cancelled| E[No alert sent]
    D -->|Not cancelled| F[Play alarm, record and get location]
    F --> G[SMS to each contact]
    F --> H[Email to contacts with an address]
```

## Getting started

The app is built for Android. You need [Flutter](https://docs.flutter.dev/get-started/install) with Dart 3.10.8 or newer, and an Android phone. A real phone is best, because alerts use the SIM card, microphone and motion sensor.

### 1. Get the code

```bash
git clone https://github.com/waqaramd55/Amaan-Safety-App.git
cd Amaan-Safety-App
flutter pub get
```

### 2. Connect Firebase

The Firebase config file is not in this repo, so the app won't build without your own.

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. Add an Android app with the package name `com.example.amaan`.
3. For Google sign-in, add your debug SHA-1 fingerprint.
4. Under **Authentication**, turn on **Email/Password** and **Google**.
5. Download `google-services.json` and put it in `android/app/`.

### 3. Run it

```bash
flutter run
```

To run the tests, use `flutter test`.

### 4. Set up alerts in the app

1. Allow the microphone, location, SMS and notification permissions when asked.
2. Add up to 5 emergency contacts.
3. Choose your voice keyword.
4. To send emails, enter a sender address. For Gmail, use an [App Password](https://support.google.com/accounts/answer/185833), not your normal password.

5. On some phones (Xiaomi, Oppo, Vivo, Samsung), also set Amaan's battery use to **Unrestricted**, or the phone may stop it in the background.

Tell your contacts before you test, because the alerts they get are real. Standard SMS charges apply.

## Project structure

```
lib/
├── main.dart       App start and routes
├── core/           Theme
├── models/         Emergency contact
├── screens/        Splash, login, setup, home and alert
└── services/       Triggers, alerts, background protection, location, email, audio and settings
```

## Tech stack

| Part | Packages |
|---|---|
| App | Flutter, Dart, Provider |
| Sign-in | Firebase Auth, Google Sign-In |
| Triggers | `shake`, `speech_to_text` |
| Alerts | `sms_sender_background`, `mailer`, `geolocator` |
| Audio | `record`, `audioplayers` |
| Password storage | `flutter_secure_storage` |
| Background | Android foreground service in Kotlin |

## Limitations

This is a student project. Don't rely on it as your only way to get help.

- Background detection stops if the phone restarts or the system closes the app. Open Amaan again to turn it back on.
- Voice detection uses the phone's speech service. It can miss words, and some phones limit it while locked. Shaking is more reliable.
- Background protection uses more battery.
- Alerts need mobile signal for SMS and internet for email.

## Team

- Muhammad Hammad
- Abdul Rahman
- Waqar Ahmed
