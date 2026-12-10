# QuizApp mobile app

Flutter mobile client for the existing Quiz Management System backend.

## Run

Start the backend on port 5005, then run from `Quiz_app`.

The app defaults to the existing server API at `http://187.127.204.45:5005`.
Override `API_BASE_URL` only when intentionally using a different backend.

```sh
flutter pub get
```

- Web browser using the existing server: `http://187.127.204.45:5005` (default).
- Local development backend: `http://localhost:5005`.
- Android emulator: `http://10.0.2.2:5005`.
- Physical phone: `http://<computer-LAN-IP>:5005`; the phone and computer
  must be on the same network, and the firewall must allow port 5005.

Pass the selected URL when building or running, for example:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5005
```

For a release APK using the existing server, the default is already configured:

```sh
flutter build apk --release
```

## Flutter source layout

- `lib/main.dart`: app entry point and theme setup.
- `lib/screens/`: app shell and individual home, explore, authentication, quiz, results, progress, and profile screens.
- `lib/core/`: HTTP client for the existing API.
- `lib/models/`: quiz question and result models.
- `lib/theme/`: app colors and backend URL.
- `lib/widgets/`: shared UI components.
