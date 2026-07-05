# Security Alert App

Security Alert App is a Flutter-based safety application designed to help users quickly respond in emergency situations. It includes onboarding, authentication, panic alert flow, safety tips, incident reporting, and location-based tracking features.

## Features

- Onboarding experience for first-time users
- Authentication and account setup flow
- Panic button and emergency alert screens
- Safety tips and educational content
- Incident reporting and history tracking
- Contact and location-based emergency support

## Tech Stack

- Flutter
- Dart
- Firebase Authentication
- Firebase Firestore / Storage
- Google Maps / location services
- Provider for state management

## Getting Started

1. Install Flutter and Dart.
2. Clone the repository.
3. Run the following commands:

   ```bash
   flutter pub get
   flutter run
   ```

4. For Firebase setup, configure your Firebase project and ensure the generated configuration files are present.

## Project Structure

- lib/ - main application code
- assets/ - images, icons, illustrations, and fonts
- android/, ios/, web/, linux/, macos/, windows/ - platform-specific project files
- test/ - widget and unit tests

## Screenshots

Add screenshots of the main app screens in the screenshots/ folder and reference them here.

- Splash / onboarding screen
- Login / signup screen
- Home / panic button screen
- Safety tips and incident report screens

Example:

```md
![Onboarding](screenshots/onboarding.png)
![Home](screenshots/home.png)
```

## Notes

- Keep local-only files such as environment variables, build output, and platform secrets out of version control.
- Review the repository's .gitignore file before committing sensitive or generated files.
