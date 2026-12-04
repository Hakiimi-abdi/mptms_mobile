## Project Setup (Firebase Configuration)

Because Firebase configuration files are excluded from version control, follow these steps after cloning the repository to run the app locally:

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed and configured
- [Firebase CLI](https://firebase.google.com/docs/cli) and [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/) installed (`dart pub global activate flutterfire_cli`)
- Access to the team's Firebase project (ask the repository owner to add your Google account to the Firebase Console)

### 1. Install Dependencies
```bash
git clone https://github.com/Hakiimi-abdi/mptms_mobile
cd mptms_mobile
flutter pub get
```
### 2. Configure Firebase
​Log in to Firebase and regenerate the local configuration files (lib/firebase_options.dart and android/app/google-services.json):
```bash
firebase login
flutterfire configure
```
When prompted, select the Firebase project and choose Android and IOS.
​(Alternative: You can also download google-services.json directly from Firebase Console > Project Settings > Your Apps and place it inside android/app/.)

​### 3. Run the App
```bash
flutter run
```
