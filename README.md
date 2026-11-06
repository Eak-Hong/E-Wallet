# E-Wallet Management System

A Flutter-based E-Wallet Management System developed as a university project. The system provides digital wallet services, transaction management, business payment features, and administrative functions.

## Project Structure

```text
University Repository/
├── E-Wallet/                 # Flutter mobile and web application
├── Firebase/                 # Firebase configuration and Cloud Functions
├── Backends/
│   ├── OneSignal/            # Push notification backend
│   └── Boss/                 # Business management backend
├── README.md
└── .gitignore
```

## Main Features

### User Wallet
- User registration and login
- User profile management
- Wallet balance
- Add Money and Withdraw Money requests
- Send and receive money
- QR code payment and receiving
- Transaction history
- Transfer PIN and email OTP security
- Session management

### Payments
- Utility bill payments
- Mobile phone top-up
- Business payments
- Transaction notifications

### Business Management
- Business wallet
- Business QR payments
- Staff management
- Business dashboard and analytics

### Administration
- User management
- Wallet management
- Transaction management
- Fraud detection
- Administrative dashboard

### Additional Features
- English, Khmer, and Chinese language support
- Light and dark themes
- Push notifications
- Transaction charts and reports

## Technologies Used

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Firebase Cloud Functions
- OneSignal
- Node.js and Express.js

## Requirements

Install the following tools before running the project:

- Flutter SDK
- Dart SDK (included with Flutter)
- Visual Studio Code or Android Studio
- Android SDK for Android development
- Node.js and npm for backend development
- Firebase CLI for Firebase deployment

## Run the Flutter Application

Open a terminal at the repository root and run:

```bash
cd E-Wallet
flutter pub get
flutter run
```

To run the web application:

```bash
cd E-Wallet
flutter run -d chrome
```

To check the Flutter project:

```bash
cd E-Wallet
flutter analyze
```

## Firebase Configuration

Firebase configuration files are located in the `Firebase/` directory.

Firebase project ID:

```text
e-wallet-83260
```

The Flutter application includes its Firebase client configuration files.

To deploy Firebase resources, install and authenticate the Firebase CLI first:

```bash
npm install -g firebase-tools
firebase login
```

Then run:

```bash
cd Firebase
firebase use e-wallet-83260
firebase deploy
```

**Important:** Firebase deployment requires appropriate access to the Firebase project. Do not deploy or overwrite production resources without authorization.

## Backend Services

The repository contains two separately maintained backend projects:

- `Backends/OneSignal/` — OneSignal push notification backend.
- `Backends/Boss/` — Business management backend.

Each backend has its own `package.json` and `package-lock.json`.

To install dependencies for a backend:

```bash
cd Backends/OneSignal
npm install
```

Or:

```bash
cd Backends/Boss
npm install
```

Backend deployment and environment configuration are managed separately. The deployed services use environment variables and private credentials that are not included in this repository.

## Security Notes

- Do not upload `.env` files, service account keys, private API keys, or other credentials.
- Configure required environment variables securely before running or deploying backend services.
- Access to Firebase services depends on the user's Firebase project permissions.
- Do not expose production credentials in source code or commit history.

## Notes for Developers

- Open the repository root when working with the complete project.
- Open `E-Wallet/` as the Flutter application project.
- Firebase configuration and deployment files are maintained in `Firebase/`.
- Backend services are maintained independently under `Backends/`.
