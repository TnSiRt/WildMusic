import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wild_music/screen/home.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:wild_music/screen/splash.dart';
import "package:wild_music/storage/theme.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.wildmusic.audio',
    androidNotificationChannelName: 'Wild Music',
    androidStopForegroundOnPause: false,
  );
  await loadTheme();
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
    final AudioPlayer player = AudioPlayer(
    );
         
    bool showSplash = true;
    
    @override
    void dispose() {
        player.dispose();
        super.dispose();
    }

    void refreshTheme() {
        setState(() {});
    }
    @override
    Widget build(BuildContext context) {
        return MaterialApp(
        home: showSplash
            ? SplashScreen(
                onFinished: () {
                    setState(() {
                        showSplash = false;
                });
            },
            )
            : HomeScreen(
                player: player,
                onThemeChanged: refreshTheme,
            ),
    );
  }
}
