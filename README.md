# Scooter Cannonball Mobile App

A Flutter-based mobile application for tracking and participating in the Scooter Cannonball rally. This app provides real-time location tracking, photo capture, scorecard viewing, and rider management features.

## Overview

The Scooter Cannonball Mobile App (SCBR) is designed for participants of the Scooter Cannonball event, enabling them to share their location, capture geotagged photos, view scorecards, and track their progress throughout the rally.

**Version:** 3.4.0+22

## Features

### Core Functionality
- **User Authentication** - Secure login system with persistent sessions
- **Real-time Location Tracking** - GPS tracking with both foreground and background location sharing
- **Photo Management** - Capture and store geotagged photos with EXIF data
- **Scorecards & Results** - View rider scorecards, standings, and event results
- **Offline Support** - Queue location and photo data when offline, sync when connected
- **Settings Management** - Configurable user preferences and tracking options

### Key Capabilities
- Background location tracking using `flutter_background_geolocation`
- Camera integration with orientation-aware photo capture
- SQLite-based local photo storage
- Connectivity monitoring and automatic sync
- Permission management for camera, location, and storage
- Sentry error tracking and monitoring
- Web view integration for event content

## Technology Stack

### Framework & Language
- **Flutter** 3.24.2
- **Dart** SDK >=2.17.2 <3.0.0

### State Management
- **flutter_bloc** 9.1.0 - BLoC pattern implementation
- **equatable** 2.0.5 - Value equality for state management

### Key Dependencies
- `flutter_background_geolocation` 4.8.0 - Background location tracking
- `camera` 0.11.0 - Camera functionality
- `sqlite_photo_api` - Local photo storage
- `connectivity_plus` 6.0.0 - Network connectivity monitoring
- `sentry_flutter` 8.13.0 - Error tracking and monitoring
- `shared_preferences` 2.0.15 - Local settings storage
- `permission_handler` 11.0.0 - Runtime permission management
- `flutter_inappwebview` 6.0.0 - In-app web content
- `device_info_plus` 11.0.0 - Device information
- `package_info_plus` 8.0.0 - App version information

## Project Structure

```
lib/
├── app.dart                  # Main app configuration
├── main.dart                 # App entry point
├── blocs/                    # BLoC state management
│   └── authentication_bloc.dart
├── cubits/                   # Cubit state management
│   ├── camera_cubit.dart
│   ├── location_cubit.dart
│   ├── pending_items_cubit.dart
│   └── permissions_cubit.dart
├── screens/                  # UI screens
│   ├── camera_screen.dart
│   ├── home_screen.dart
│   ├── login_screen/
│   ├── main_screen/
│   ├── preview_screen.dart
│   ├── scorecards_screen.dart
│   ├── settings_screen.dart
│   ├── splash_screen.dart
│   ├── verify_permissions_screen.dart
│   └── webview_screen.dart
├── services/                 # Business logic services
│   ├── connectivity_service.dart
│   ├── location_service.dart
│   └── snackbar_service.dart
├── widgets/                  # Reusable UI components
├── core/                     # Core utilities and constants
└── mixins/                   # Shared mixins

packages/
├── authentication_repository/  # Authentication logic
├── photo_repository/           # Photo management
├── photo_api/                  # Photo API interface
├── sqlite_photo_api/           # SQLite photo implementation
└── user_repository/            # User data management
```

## Getting Started

### Prerequisites
- Flutter 3.24.2 (managed via FVM)
- Dart SDK >=2.17.2
- Android Studio / Xcode for mobile development
- FVM (Flutter Version Management) installed

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd cannonball-mobile
   ```

2. **Install FVM and Flutter version**
   ```bash
   fvm install 3.24.2
   fvm use 3.24.2
   ```

3. **Install dependencies**
   ```bash
   fvm flutter pub get
   ```

4. **Generate launcher icons**
   ```bash
   fvm flutter pub run flutter_launcher_icons
   ```

5. **Generate splash screens**
   ```bash
   fvm flutter pub run flutter_native_splash:create
   ```

### Running the App

**Development mode:**
```bash
fvm flutter run
```

**Release mode:**
```bash
fvm flutter run --release
```

**Platform-specific:**
```bash
# Android
fvm flutter run -d android

# iOS
fvm flutter run -d ios

# Web
fvm flutter run -d chrome

# Windows
fvm flutter run -d windows
```

## Configuration

### Environment Setup

The app connects to the Scooter Cannonball API at `speedy.scootercannonball.com`. Background location tracking is configured to POST location data to user-specific endpoints.

### Permissions

The app requires the following permissions:
- **Location** - For GPS tracking (both foreground and background)
- **Camera** - For capturing photos at checkpoints
- **Storage** - For saving photos locally
- **Internet** - For API communication and data sync

### Settings

Users can configure:
- Background location tracking on/off
- Distance filter for location updates
- Photo quality and compression
- Notification preferences

## Architecture

### State Management Pattern

The app uses the BLoC (Business Logic Component) pattern with:
- **BLoCs** for complex authentication flows
- **Cubits** for simpler state management (camera, location, permissions)
- **Repositories** for data access abstraction
- **Services** for business logic

### Data Flow

1. UI triggers events/methods in Cubits/BLoCs
2. Cubits/BLoCs interact with Repositories and Services
3. Repositories communicate with APIs and local storage
4. State changes propagate back to UI via streams

### Local Storage

- **SQLite** - Photo metadata and local storage
- **SharedPreferences** - User settings and preferences
- **Background Geolocation DB** - Location data queue

## Building for Release

### Android
```bash
fvm flutter build apk --release
fvm flutter build appbundle --release
```

### iOS
```bash
fvm flutter build ios --release
```

### Web
```bash
fvm flutter build web --release
```

## Testing

Run tests:
```bash
fvm flutter test
```

## Load Testing

The project includes a k6 load testing script (`scripts.js`) for testing the location API endpoints.

```bash
k6 run scripts.js
```

## Monitoring

Error tracking and performance monitoring is provided by Sentry. Check the Sentry dashboard for crash reports and performance metrics.

## Development Guidelines

### Code Style
- Follow the Flutter/Dart style guide
- Use `analysis_options.yaml` for linting rules
- Run `flutter analyze` before committing

### Adding Features
1. Create feature branch from main
2. Implement using BLoC/Cubit pattern
3. Update repositories if data layer changes needed
4. Add tests for new functionality
5. Update documentation

### Debugging
- Use Flutter DevTools for performance profiling
- Check Sentry for production errors
- Enable verbose logging in `devtools_options.yaml`

## Platform Support

- Android (API 29+)
- iOS
- Web
- Windows

## License

Private repository - not for public distribution.

## Support

For issues or questions, contact the Scooter Cannonball technical team.
