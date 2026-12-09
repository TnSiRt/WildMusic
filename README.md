# 🎵 Wild Music — Offline Android Audio Player (Flutter)

Sleek, customizable offline audio player for Android built with **Flutter** and **Dart**, featuring background system media controls, dynamic playlist cover grids, and a real-time HEX theme customizer.

<p align="center">
  <img src="screenshots/splashScreen.jpg" width="220" alt="Start screen">&nbsp;&nbsp;
  <img src="screenshots/playerScreen.jpg" width="220" alt="Player">&nbsp;&nbsp;
  <img src="screenshots/SettingsScreen1.jpg" width="220" alt="Theme Editor">&nbsp;&nbsp;
  <img src="screenshots/SettingsScreen.jpg" width="220" alt="Presets Theme">&nbsp;&nbsp;
  <img src="screenshots/CollectionScreen.jpg" width="220" alt="PlayList">&nbsp;&nbsp;
  <img src="screenshots/CollectionAdd.jpg" width="220" alt="Select track for playlist">&nbsp;&nbsp;
</p>

## ✨ Features

- **Background Playback & System Media Controls:** Seamless background audio streaming powered by `just_audio` and `just_audio_background` with lockscreen and notification shade mini-player controls.
- **Local Media Indexing & Artwork Caching:** Fast device audio scanning (`device_audio_query`) with local album artwork caching (`artwork_storage.dart`), search, and queue management (`queue.dart`).
- **Smart Playlists:** Create custom playlists with dynamic 2×2 cover art collages automatically composed from track artworks.
- **Deep Theme Customization:** Curated theme presets (`themePreset.dart`) plus a custom HEX color editor with live UI preview persisted locally via `shared_preferences`.

## 🛠️ Tech Stack

| Technology | Purpose |
| :--- | :--- |
| **Flutter / Dart** | Cross-platform UI & reactive state architecture |
| **`just_audio`** | Core audio playback engine & queue handling |
| **`just_audio_background`** | Android foreground service & notification shade controls |
| **`device_audio_query`** | Local storage audio scanning & metadata extraction |
| **`shared_preferences`** | Local persistence for playlists, custom themes & settings |

## 📂 Project Structure

```text
wild_music/
├── lib/
│   ├── model/
│   │   ├── playlist.dart            # Playlist entity model
│   │   └── themePreset.dart         # Built-in theme presets
│   ├── screen/
│   │   ├── splash.dart              # Animated equalizer splash screen
│   │   ├── home.dart                # Main library, playlists & mini-player
│   │   ├── player.dart              # Full-screen Now Playing view
│   │   ├── playlist.dart            # Playlist detail & 2x2 cover view
│   │   ├── queue.dart               # Playback queue manager
│   │   ├── song_piuker.dart         # Multi-select track picker for playlists
│   │   └── settings.dart            # Theme presets & HEX color editor
│   ├── storage/
│   │   ├── media_service.dart       # Audio service & background player wrapper
│   │   ├── playlist_storage.dart    # Playlist persistence layer
│   │   ├── artwork_storage.dart     # Album cover caching
│   │   └── theme.dart               # Theme state & HEX persistence
│   ├── widget/                      # Reusable player, playlist & artwork widgets
│   └── main.dart                    # Application entry point
└── pubspec.yaml
```

## 🚀 Getting Started

```bash
git clone https://github.com/TnSiRt/Wild-Music.git
cd Wild-Music
flutter pub get
flutter run
```
