# Flutter Auth App (Starter)

A starter Flutter project containing the first screens of a mobile app:

- **Welcome screen** — the app's landing page with **Sign In** and **Sign Up** buttons
- **Sign In screen** — email + password form with validation
- **Sign Up screen** — name + email + password + confirm password form with validation

## Project structure

```
lib/
  main.dart                     # App entry point, theme, routes to WelcomeScreen
  screens/
    welcome_screen.dart         # First page: Sign In / Sign Up choice
    sign_in_screen.dart         # Sign in form
    sign_up_screen.dart         # Sign up form
  widgets/
    primary_button.dart         # Reusable filled/outlined buttons
    auth_text_field.dart        # Reusable styled text field
```

## How to run it

1. Make sure you have [Flutter installed](https://docs.flutter.dev/get-started/install).
2. Unzip/copy this project folder anywhere on your machine.
3. From inside the project folder, install dependencies:

   ```bash
   flutter pub get
   ```

4. Run on a connected device/emulator:

   ```bash
   flutter run
   ```

## What's next

Right now, tapping "Sign In" or "Sign Up" just shows a placeholder success message after a short delay — there's no real backend yet. Good next steps:

- Hook up real authentication (Firebase Auth, Supabase, or your own REST API)
- Add a "Home" screen to navigate to after a successful sign in
- Add form persistence / secure token storage (e.g. `flutter_secure_storage`)
- Add social sign-in buttons (Google/Apple) if needed

Let me know which of these you'd like to tackle next, and I can build it out.
