import 'package:flutter/material.dart';
import 'package:word_game/Words/word_list4.dart';
import 'dart:math';
import 'dart:async';
import 'package:word_game/base_game.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:word_game/Words/game_extensions_classes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // Firebase'i başlat
  // Uygulama başladığında kullanıcıyı anonim olarak otantik et
  try {
    await FirebaseAuth.instance.signInAnonymously();
    print("Anonim kullanıcı girişi başarılı.");
  } catch (e) {
    print("Anonim kullanıcı girişinde hata: $e");
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lingo Oyunu',
      theme: ThemeData(primaryColor: Colors.blue),
      home: const GamePage4(),
    );
  }
}


class GamePage4 extends StatelessWidget {
  const GamePage4({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lingo Oyunu')),
      body: const RandomWordScreen(),
    );
  }
}



class RandomWordScreen extends StatefulWidget {
  const RandomWordScreen({super.key});
  @override
  _RandomWordScreenState createState() => _RandomWordScreenState();
}

class _RandomWordScreenState extends State<RandomWordScreen> {
  // Başlangıçta puanları yükle
  Future<void> _loadScores() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _toplamAltin = data['totalGold'] ?? 0;
          _toplamElmas = data['totalDiamond'] ?? 0;
        });
      }
    }
  }
  // Oyundan sonra puanları kaydet ve güncelle
  Future<void> _saveScores(int currentGold, int currentDiamond) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Toplam puanı güncelle ve kaydet
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'totalGold': FieldValue.increment(currentGold),
        'totalDiamond': FieldValue.increment(currentDiamond),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Oynanan oyunun detaylarını kaydet
      await FirebaseFirestore.instance.collection('scores').add({
        'userId': user.uid,
        'score': currentGold,
        'diamond': currentDiamond,
        'guesses': _guessHistoryWithColors.length,
        'win': _guessHistoryWithColors.length <= 6, // Kazandıysa doğru, değilse yanlış
        'timeRemaining': _remainingTime,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  // Mevcut _saveScores metodu yerine veya ek olarak
  // Oyunun mevcut durumunu kaydeder.
  Future<void> _saveGameState() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Sadece toplam puanları ve oynanmamış kelime listesini kaydet.
    Map<String, dynamic> dataToSave = {
      //'totalGold': _toplamAltin,
      //'totalDiamond': _toplamElmas,
      'availableWords': _availableWords,
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    // Veriyi Firestore'a kaydet.
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      dataToSave,
      SetOptions(merge: true),
    );
  }

  // Oyunun mevcut durumunu Firebase'den yükler.
  // Bu metot artık puanları yüklemek için değil, sadece oyun durumunu yüklemek için kullanılacak.
  Future<void> _loadGameState() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _initializeWords();
      _startNewGame();
      return;
    }

    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    setState(() {
      // Sadece kelime listesini yükle. Puanlar ayrı bir metodla yüklenecek.
      _availableWords = List<String>.from(doc.data()?['availableWords'] ?? []);

      if (_availableWords.isEmpty) {
        _initializeWords();
      }
    });

    _startNewGame();
    print("Kayıtlı kelime listesi yüklendi, yeni oyun başlatıldı.");
  }


  late String _targetWord;
  List<String> _currentGuess = [];
  List<Map<String, dynamic>> _guessHistoryWithColors = [];
  Map<String, Color> _keyColors = {};
  Timer? _timer;
  int _remainingTime = 90;
  bool _isGameOver = false;
  int _altin = 0;
  int _elmas = 0;
  int _toplamAltin = 0;
  int _toplamElmas = 0;

  bool _scoresLoaded = false;

  @override
  void initState() {
    super.initState();
    // Önce puanları yükle
    _loadScores().then((_) {
      setState(() {
        _scoresLoaded = true;
      });
      // Puanlar yüklendikten sonra oyun durumunu başlat
      _loadGameState();
    });
  }
  // Mevcut kelime listesini oyun boyunca kullanmak için bir kopya oluşturalım
  // Böylece oynanan kelimeleri bu listeden çıkarabiliriz.
  List<String> _availableWords = [];


  // Kelime listesini ilk kez başlatma metodu
  void _initializeWords() {
    _availableWords = List.from(WordLists4.fourLetterGameWords1);
    _availableWords.shuffle(); // Kelimeleri karıştır
  }

  void _startNewGame() {
    _timer?.cancel();
    setState(() {
      _remainingTime = 90;
      _isGameOver = false;
      int _altin = 0;
      int _elmas = 0;
      _guessHistoryWithColors = []; // Geçmişi sıfırla
      _currentGuess = []; // Mevcut tahmini sıfırla
      _keyColors = {}; // Klavye renklerini sıfırla
    });
    _pickRandomWord(); // Yeni kelime seçimi burada yapılmalı
    if (!_isGameOver) { // Eğer kelime seçildiyse (yani liste boş değilse) zamanlayıcıyı başlat
      _startTimer();
    }
  }

  void _puanHesapla(bool kazandi, int tahminSayisi) {
    setState(() {
      if (kazandi) {
        // Temel altın puanı
        _altin = (6 - tahminSayisi + 1) * 10;

        // Zaman bonusu
        _altin += _remainingTime;

        // Elmas kazanma koşulları
        if (tahminSayisi == 1) _elmas = 3;
        else if (tahminSayisi <= 3) _elmas = 1;

        if (_remainingTime > 60) _elmas += 2;

        // Özel kelime bonusları
        if (_targetWord.split('').toSet().length == _targetWord.length) {
          _altin += 20;
          _elmas += 1;
        }

        if (_targetWord.contains('Ğ') || _targetWord.contains('Ş')) {
          _altin += 15;
        }
      } else {
        _altin = 5;
        _elmas = 0;
      }

      _toplamAltin += _altin;
      _toplamElmas += _elmas;
    });
    _saveScores(_altin, _elmas);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingTime > 0) {
          _remainingTime--;
        } else {
          _timer?.cancel();
          _isGameOver = true;
          _puanHesapla(false, _guessHistoryWithColors.length);
          _showResultDialog('Süre doldu! Doğru kelime: $_targetWord');
        }
      });
    });
  }

  void _pickRandomWord() {
    if (_availableWords.isEmpty) {
      _isGameOver = true; // Oyunu bitir
      _timer?.cancel(); // Zamanlayıcıyı durdur
      _showWordsEndedDialog(); // Kelimeler bitti uyarısını göster
      return; // Metottan çık
    }

    final random = Random();
    setState(() {
      int randomIndex = random.nextInt(_availableWords.length);
      _targetWord = _availableWords[randomIndex];
      _availableWords.removeAt(randomIndex);

      // Oyun durumunu sıfırla
      _currentGuess = [];
      _guessHistoryWithColors = [];
      _keyColors = {};
    });
  }

  void _onKeyPressed(String letter) {
    if (_currentGuess.length < 4) {
      setState(() {
        _currentGuess.add(letter);
      });
    }
  }

  void _onDeletePressed() {
    if (_currentGuess.isNotEmpty) {
      setState(() {
        _currentGuess.removeLast();
      });
    }
  }

  void _onSubmitPressed() {
    if (_currentGuess.length == 4) {
      final guess = _currentGuess.join();

      bool isValid = WordLists4.fourLetterWords.contains(guess);

      if (!isValid) {
        _showTempMessage('Geçersiz kelime! Lütfen listeden bir kelime girin.');
        return;
      }

      if (_targetWord == null || _targetWord.isEmpty) return;
      List<String> targetLetters = _targetWord.split('');
      List<String> guessLetters = List.from(_currentGuess);
      List<Color> currentGuessColors = List.filled(4, Colors.grey.shade300);
      final newKeyColors = Map<String, Color>.from(_keyColors ?? {});

      // First pass: Mark green letters and "consume" them from targetLetters
      for (int i = 0; i < 4; i++) {
        if (guessLetters[i] == targetLetters[i]) {
          currentGuessColors[i] = HexColor.fromHex('#008117');
          newKeyColors[guessLetters[i]] = Colors.green;
          targetLetters[i] = ''; // Mark as consumed
          guessLetters[i] = ''; // Mark as consumed
        }
      }

      // Second pass: Mark orange letters
      for (int i = 0; i < 4; i++) {
        if (guessLetters[i] != '') { // If not already consumed (green)
          final letter = guessLetters[i];
          final targetIndex = targetLetters.indexOf(letter);
          if (targetIndex != -1) {
            currentGuessColors[i] = Colors.orange;
            // Only set to orange if not already green
            if (newKeyColors[letter] != Colors.green) {
              newKeyColors[letter] = Colors.orange;
            }
            targetLetters[targetIndex] = ''; // Consume the letter from target
          } else {
            // If the letter is not in the remaining target (meaning it's not present
            // or all instances are already consumed by green/orange matches)
            if (newKeyColors[letter] == null || newKeyColors[letter] != Colors.green) {
              newKeyColors[letter] = Colors.grey;
            }
          }
        }
      }

      setState(() {
        _guessHistoryWithColors.add({
          'guess': List<String>.from(_currentGuess),
          'colors': List<Color>.from(currentGuessColors),
        });
        _currentGuess = [];
        _keyColors = newKeyColors;
      });

      // Oyun bitti mi kontrolü
      if (guess == _targetWord) {
        _timer?.cancel();
        _puanHesapla(true, _guessHistoryWithColors.length);
        // Oyun bitti, şimdi puanları ve durumu kaydedelim
        _saveScores(_altin, _elmas); // Puanları kaydeden metod
        _saveGameState(); // Oyun durumunu kaydeden metod
        _showResultDialog('Tebrikler! Kelimeyi buldunuz: $_targetWord\nKazandığınız Puan: $_altin Altın, $_elmas Elmas');
      } else if (_guessHistoryWithColors.length >= 4) {
        _timer?.cancel();
        _puanHesapla(false, _guessHistoryWithColors.length);
        // Oyun bitti, şimdi puanları ve durumu kaydedelim
        _saveScores(_altin, _elmas);
        _saveGameState();
        _showResultDialog('Maalesef bilemediniz. Doğru kelime: $_targetWord\nKazandığınız Puan: $_altin Altın');
      }
    }

    // Burada oyun durumunu kaydet
    //_saveGameState();
  }

  Widget _buildLetterBox(String? letter, Color boxColor, {bool isCurrentGuess = false}) {
    Color textColor = boxColor == Colors.white || boxColor == Colors.grey.shade300 ? Colors.black : Colors.white;

    return Container(
      width: 60,
      height: 60,
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: boxColor,
        border: Border.all(
          color: isCurrentGuess ? Colors.blue.shade300 : Colors.grey.shade400,
          width: isCurrentGuess ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          letter ?? '',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildKeyboardButton(String letter) {
    Color buttonColor = _keyColors[letter] ?? Colors.grey.shade200;

    return Container(
      margin: const EdgeInsets.all(2),
      child: Material(
        color: buttonColor,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => _onKeyPressed(letter),
          child: Container(
            width: _getButtonWidth(letter),
            height: 48,
            alignment: Alignment.center,
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: buttonColor == Colors.grey.shade200 ? Colors.black : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _getButtonWidth(String letter) {
    const double defaultWidth = 32;
    return defaultWidth;
  }

  Widget _buildSpecialButton({
    required double width,
    required Widget child,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: width,
      height: 48,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onPressed,
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _buildScoreDisplay() {
    if (!_scoresLoaded) {
      // Puanlar yüklenene kadar bir yüklenme göstergesi gösterin
      return const CircularProgressIndicator();
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.blueGrey[800],
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Column(
            children: [
              const Icon(Icons.monetization_on, color: Colors.yellow, size: 30),
              Text('$_toplamAltin', style: const TextStyle(color: Colors.white)),
            ],
          ),
          const SizedBox(width: 20),
          Column(
            children: [
              const Icon(Icons.diamond, color: Colors.lightBlueAccent, size: 30),
              Text('$_toplamElmas', style: const TextStyle(color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                _buildScoreDisplay(),
                const SizedBox(height: 10),
                Text(

                  'Kalan Süre: $_remainingTime saniye',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _remainingTime <= 30 ?  HexColor.fromHex('#E18335') : Colors.black,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _guessHistoryWithColors.length,
              itemBuilder: (context, index) {
                final guessData = _guessHistoryWithColors[index];
                final guess = guessData['guess'] as List<String>;
                final colors = guessData['colors'] as List<Color>;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    return _buildLetterBox(guess[i], colors[i]);
                  }),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              return _buildLetterBox(i < _currentGuess.length ? _currentGuess[i] : null, Colors.white, isCurrentGuess: true);
            }),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.grey.shade100,
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['E','R','T','Y','U','I','O','P','Ğ','Ü']
                        .map((letter) => _buildKeyboardButton(letter))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 5),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['A','S','D','F','G','H','J','K','L','Ş','İ']
                        .map((letter) => _buildKeyboardButton(letter))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 5),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['Z','X','C','V','B','N','M','Ö','Ç']
                        .map((letter) => _buildKeyboardButton(letter))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSpecialButton(
                      width: 70,
                      child: const Icon(Icons.backspace, color: Colors.white),
                      color: Colors.red.shade300,
                      onPressed: _onDeletePressed,
                    ),
                    const SizedBox(width: 10),
                    _buildSpecialButton(
                      width: 90,
                      child: const Text('OK', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      color: Colors.green.shade300,
                      onPressed: _onSubmitPressed,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTempMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showResultDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oyun Sonucu'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _startNewGame(); // Yeni bir oyun başlat
            },
            child: const Text('Yeni Oyun'),
          ),
        ],
      ),
    );
  }

  void _showWordsEndedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Tüm Kelimeler Tamamlandı!'),
        content: const Text('Tebrikler! Oyundaki tüm kelimeleri tamamladınız. Yeni bir oyun başlatmak ister misiniz?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Diyaloğu kapat
              _initializeWords(); // Kelime listesini yeniden yükle ve karıştır
              _startNewGame(); // Yeni bir oyun başlat
            },
            child: const Text('Yeni Oyun Başlat'),
          ),
          TextButton(
            onPressed: () {
              // Uygulamayı kapatma veya ana menüye dönme gibi bir işlem yapabilirsiniz
              // Şu an için sadece diyaloğu kapatıp mevcut ekranda kalalım
              Navigator.pop(context);
            },
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }
}
