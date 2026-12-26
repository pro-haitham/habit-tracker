# Firebase Setup Guide for Habit Tracker

Optional Email Sign-In and Multi-Device Cloud Sync use Firebase Authentication and Cloud Firestore.

> **Note:** The app works 100% offline out-of-the-box without Firebase. Follow these steps only if you want to connect your own Firebase project for cloud sync across devices.

---

### Step 1: Install Firebase CLI & Connect Your Firebase Project

Run the following commands in your PowerShell terminal:

1. **Install Firebase CLI globally (if not installed):**
   ```bash
   npm install -g firebase-tools
   ```

2. **Log in to Firebase CLI:**
   ```bash
   firebase login
   ```

3. **Activate FlutterFire CLI globally:**
   ```bash
   dart pub global activate flutterfire_cli
   ```

4. **Configure Firebase for your app:**
   ```bash
   flutterfire configure
   ```
   *Follow the prompts to select or create your Firebase project and select your target platforms (Android, Web, iOS, Windows).*

---

### Step 2: Enable Email/Password Authentication

1. Open the [Firebase Console](https://console.firebase.google.com/).
2. Select your Firebase project.
3. Go to **Build -> Authentication** in the left sidebar.
4. Click the **Get Started** button (if first time).
5. Select **Email/Password** under **Native providers**.
6. Toggle **Enable** for Email/Password and click **Save**.

---

### Step 3: Enable Cloud Firestore & Security Rules

1. In the Firebase Console, go to **Build -> Firestore Database**.
2. Click **Create database** (choose your default location).
3. Go to the **Rules** tab at the top.
4. Replace the existing rules with the contents of `firestore.rules`:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

5. Click **Publish**.

---

### Done!
Launch your app (`flutter run -d chrome` or on Android). Open **Stationery Settings -> Account & Cloud Sync** to create an account and sync your habits across devices!
