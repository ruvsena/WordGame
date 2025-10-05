import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'Pages/play_4letter_game.dart';
import 'Pages/play_5letter_game.dart';
import 'Pages/play_6letter_game.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'Providers/score_provider.dart';
import 'custom_game_header.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Uygulama başladığında kullanıcıyı anonim olarak otantik et
  try {
    await FirebaseAuth.instance.signInAnonymously();
    print("Anonim kullanıcı girişi başarılı.");
  } catch (e) {
    print("Anonim kullanıcı girişinde hata: $e");
  }

  runApp(
    ChangeNotifierProvider(
      create: (context) => ScoreModel(),
      child: const MyApp(),
    ),
  );
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Oyunummm',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: '',),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  void initState() {
    super.initState();
    _loadScores();

    // Uygulama başladığında puanları yükle

    //Provider.of<ScoreModel>(context, listen: false).loadScoresFromDatabase(userId: 'testUser1');
  }
  Future<void> _loadScores() async {final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    // Firebase'den gelen dinamik kullanıcı kimliğini kullanın
    await Provider.of<ScoreModel>(context, listen: false).loadScoresFromDatabase(userId: user.uid);
    print('Firebase UID: ${user.uid}'); // UID'yi konsola yazdırın
  }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CustomGameHeader(),
           Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Text('Oyuna başlayın:'),
                 const SizedBox(height: 20),
                 ElevatedButton(
                   onPressed: () {
                     Navigator.push(
                       context,
                       MaterialPageRoute(builder: (context) => const GamePage4()),
                     );
                   },
                   child: const Text('4 Harfli Kelimeleri bul'),

                 ),
                 const SizedBox(height: 20),
                 ElevatedButton(
                   onPressed: () {
                     Navigator.push(
                       context,
                       MaterialPageRoute(builder: (context) => const GamePage5()),
                     );
                   },
                   child: const Text('5 Harfli Kelimeleri bul'),

                 ),
                 const SizedBox(height: 20),
                 ElevatedButton(
                     onPressed: () {
                       Navigator.push(
                         context,
                         MaterialPageRoute(builder: (context) => const GamePage6()),
                       );
                     },
                     child: const Text('6 Harfli Kelimeleri bul'),

              ),],
            ),),
          ],
        ), // This trailing comma makes auto-formatting nicer for build methods.
      ),
    );
  }
}
