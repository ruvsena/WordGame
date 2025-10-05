import 'package:flutter/material.dart';



extension HexColor on Color {
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}

class GameUI extends StatelessWidget {
  final int wordLength;
  final Widget scoreDisplay;
  final int remainingTime;
  final List<Map<String, dynamic>> guessHistoryWithColors;
  final List<String> currentGuess;
  final Function(String) onKeyPressed;
  final VoidCallback onDeletePressed;
  final VoidCallback onSubmitPressed;
  final Map<String, Color> keyColors;
  final Color timeWarningColor;

  const GameUI({
    super.key,
    required this.wordLength,
    required this.scoreDisplay,
    required this.remainingTime,
    required this.guessHistoryWithColors,
    required this.currentGuess,
    required this.onKeyPressed,
    required this.onDeletePressed,
    required this.onSubmitPressed,
    required this.keyColors,
    required this.timeWarningColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          // Üst bilgi alanı
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                scoreDisplay,
                const SizedBox(height: 10),
                Text(
                  'Kalan Süre: $remainingTime saniye',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: remainingTime <= 30 ? timeWarningColor : Colors.black,
                  ),
                ),
              ],
            ),
          ),

          // Tahmin geçmişi
          Expanded(
            child: ListView.builder(
              itemCount: guessHistoryWithColors.length,
              itemBuilder: (context, index) {
                final guessData = guessHistoryWithColors[index];
                final guess = guessData['guess'] as List<String>;
                final colors = guessData['colors'] as List<Color>;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(wordLength, (i) {
                    return _buildLetterBox(guess[i], colors[i]);
                  }),
                );
              },
            ),
          ),

          // Mevcut tahmin satırı
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(wordLength, (i) {
              return _buildLetterBox(
                  i < currentGuess.length ? currentGuess[i] : null,
                  Colors.white,
                  isCurrentGuess: true
              );
            }),
          ),
          const SizedBox(height: 10),

          // Klavye bölümü
          _buildKeyboard(),
        ],
      ),
    );
  }

  Widget _buildLetterBox(String? letter, Color boxColor, {bool isCurrentGuess = false}) {
    final boxSize = wordLength == 6 ? 48.0 : 52.0;
    final fontSize = wordLength == 6 ? 26.0 : 28.0;

    return Container(
      width: boxSize,
      height: boxSize,
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: boxColor,
        border: Border.all(
          color: isCurrentGuess ? timeWarningColor : Colors.grey.shade400,
          width: isCurrentGuess ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          letter ?? '',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: boxColor == Colors.white || boxColor == Colors.grey.shade300
                ? Colors.black
                : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildKeyboard() {
    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.grey.shade100,
      child: Column(
        children: [
          _buildKeyboardRow(['Q','W','E','R','T','Y','U','I','O','P','Ğ','Ü']),
          const SizedBox(height: 5),
          _buildKeyboardRow(['A','S','D','F','G','H','J','K','L','Ş','İ']),
          const SizedBox(height: 5),
          _buildKeyboardRow(['Z','X','C','V','B','N','M','Ö','Ç']),
          const SizedBox(height: 5),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildKeyboardRow(List<String> letters) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: letters.map((letter) => _buildKeyboardButton(letter)).toList(),
      ),
    );
  }

  Widget _buildKeyboardButton(String letter) {
    return Container(
      margin: const EdgeInsets.all(2),
      child: Material(
        color: keyColors[letter] ?? Colors.grey.shade200,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => onKeyPressed(letter),
          child: Container(
            width: _getButtonWidth(letter),
            height: 48,
            alignment: Alignment.center,
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: (keyColors[letter] ?? Colors.grey.shade200) == Colors.grey.shade200
                    ? Colors.black
                    : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildSpecialButton(
          width: 70,
          child: const Icon(Icons.backspace, color: Colors.white),
          color: Colors.red.shade300,
          onPressed: onDeletePressed,
        ),
        const SizedBox(width: 10),
        _buildSpecialButton(
          width: 90,
          child: const Text('OK', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          color: Colors.green.shade300,
          onPressed: onSubmitPressed,
        ),
      ],
    );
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

  double _getButtonWidth(String letter) {
    const double defaultWidth = 32;
    const double wideWidth = 36;

    final turkishWideLetters = ['Ğ', 'Ü', 'Ş', 'İ', 'Ö', 'Ç'];
    return turkishWideLetters.contains(letter) ? wideWidth : defaultWidth;
  }
}