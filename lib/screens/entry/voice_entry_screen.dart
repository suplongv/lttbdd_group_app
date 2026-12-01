import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';

class VoiceEntryScreen extends StatefulWidget {
  const VoiceEntryScreen({super.key});

  @override
  State<VoiceEntryScreen> createState() => _VoiceEntryScreenState();
}

class _VoiceEntryScreenState extends State<VoiceEntryScreen>
    with SingleTickerProviderStateMixin {
  final _textController = TextEditingController();
  late AnimationController _waveController;
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _speechAvailable = false;

  static const List<double> _baseHeights = [
    22, 34, 52, 28, 62, 42, 72, 30, 56, 40, 26, 48, 22
  ];

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _initSpeech();
  }

  void _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onError: (val) {
          if (mounted) setState(() => _isListening = false);
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) {
              setState(() {
                _isListening = false;
                _waveController.stop();
              });
            }
          }
        },
      );

      if (_speechAvailable) {
        _startListening();
      } else {
        if (_textController.text.isEmpty) {
          _textController.text = 'Ăn trưa 150k';
        }
      }
    } catch (e) {
      if (_textController.text.isEmpty) {
        _textController.text = 'Ăn trưa 150k';
      }
    }
  }

  void _startListening() async {
    if (!_speechAvailable) return;
    setState(() {
      _isListening = true;
      _waveController.repeat(reverse: true);
    });

    try {
      final systemLocale = await _speech.systemLocale();
      final targetLocale = systemLocale?.localeId ?? 'vi_VN';

      await _speech.listen(
        onResult: (result) {
          if (mounted) {
            setState(() {
              _textController.text = result.recognizedWords;
            });
          }
        },
        listenOptions: stt.SpeechListenOptions(
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
          localeId: targetLocale,
        ),
      );
    } catch (_) {
      await _speech.listen(
        onResult: (result) {
          if (mounted) {
            setState(() {
              _textController.text = result.recognizedWords;
            });
          }
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
        ),
      );
    }
  }

  void _stopListening() async {
    await _speech.stop();
    if (mounted) {
      setState(() {
        _isListening = false;
        _waveController.stop();
        if (_textController.text.trim().isEmpty) {
          _textController.text = 'Ăn trưa 150k';
        }
      });
    }
  }

  void _toggleMic() {
    if (_isListening) {
      _stopListening();
    } else {
      _startListening();
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _textController.dispose();
    _speech.stop();
    super.dispose();
  }

  void _parseAndSaveVoice() {
    final raw = _textController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nói hoặc nhập nội dung giao dịch (VD: Ăn trưa 150k)'),
        ),
      );
      return;
    }

    final lower = raw.toLowerCase();
    double amount = 0;
    final regex = RegExp(r'(\d+(?:[.,]\d+)?)\s*(k|nghìn|nghin|tr|triệu|trieu|đ|d)?');
    final match = regex.firstMatch(lower);
    if (match != null) {
      final numStr = match.group(1)!.replaceAll(',', '.');
      final baseVal = double.tryParse(numStr) ?? 0;
      final unit = match.group(2) ?? '';
      if (unit == 'k' || unit == 'nghìn' || unit == 'nghin') {
        amount = baseVal * 1000;
      } else if (unit == 'tr' || unit == 'triệu' || unit == 'trieu') {
        amount = baseVal * 1000000;
      } else {
        final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
        amount = double.tryParse(digitsOnly) ?? baseVal;
      }
    }

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không nhận diện được số tiền. Hãy thử VD: "Ăn trưa 150k"'),
          backgroundColor: AppColors.expenseRed,
        ),
      );
      return;
    }

    final provider = context.read<ExpenseProvider>();
    final isIncome = lower.contains('lương') ||
        lower.contains('thưởng') ||
        lower.contains('thu nhập') ||
        lower.contains('nhận tiền');

    if (isIncome) {
      provider.addIncome(
        amount: amount,
        categoryId: 'salary',
        categoryName: 'Tiền lương',
        note: raw,
      );
    } else {
      String catId = 'other';
      String catName = 'Khác';

      if (lower.contains('cà phê') ||
          lower.contains('ca phe') ||
          lower.contains('cafe') ||
          lower.contains('phê') ||
          lower.contains('cf') ||
          lower.contains('ăn') ||
          lower.contains('an') ||
          lower.contains('cơm') ||
          lower.contains('com') ||
          lower.contains('trà') ||
          lower.contains('tra') ||
          lower.contains('phở') ||
          lower.contains('bún') ||
          lower.contains('mì') ||
          lower.contains('bánh') ||
          lower.contains('uống') ||
          lower.contains('lẩu') ||
          lower.contains('nướng') ||
          lower.contains('chè') ||
          lower.contains('kem') ||
          lower.contains('sinh tố')) {
        catId = 'food';
        catName = 'Ăn uống';
      } else if (lower.contains('xăng') ||
          lower.contains('xe') ||
          lower.contains('grab') ||
          lower.contains('be') ||
          lower.contains('gojek') ||
          lower.contains('taxi') ||
          lower.contains('gửi xe') ||
          lower.contains('vé')) {
        catId = 'transport';
        catName = 'Đi lại';
      } else if (lower.contains('áo') ||
          lower.contains('quần') ||
          lower.contains('giày') ||
          lower.contains('dép') ||
          lower.contains('váy') ||
          lower.contains('đầm')) {
        catId = 'clothes';
        catName = 'Quần áo';
      } else if (lower.contains('mỹ phẩm') ||
          lower.contains('son') ||
          lower.contains('phấn') ||
          lower.contains('skincare') ||
          lower.contains('nước hoa')) {
        catId = 'cosmetics';
        catName = 'Mỹ phẩm';
      } else if (lower.contains('siêu thị') ||
          lower.contains('chợ') ||
          lower.contains('tạp hóa') ||
          lower.contains('shopee') ||
          lower.contains('đồ dùng')) {
        catId = 'daily';
        catName = 'Chi tiêu hàng ngày';
      } else if (lower.contains('nhà') ||
          lower.contains('trọ') ||
          lower.contains('phòng') ||
          lower.contains('chung cư')) {
        catId = 'housing';
        catName = 'Tiền nhà';
      } else if (lower.contains('điện') ||
          lower.contains('nước') ||
          lower.contains('internet') ||
          lower.contains('wifi') ||
          lower.contains('4g')) {
        catId = 'utilities';
        catName = 'Tiền điện, nước';
      } else if (lower.contains('nạp thẻ') ||
          lower.contains('điện thoại') ||
          lower.contains('data') ||
          lower.contains('sim')) {
        catId = 'telecom';
        catName = 'Phí liên lạc';
      } else if (lower.contains('thuốc') ||
          lower.contains('khám') ||
          lower.contains('bác sĩ') ||
          lower.contains('bệnh viện')) {
        catId = 'health';
        catName = 'Y tế';
      } else if (lower.contains('sách') ||
          lower.contains('học') ||
          lower.contains('vở') ||
          lower.contains('khóa học')) {
        catId = 'education';
        catName = 'Giáo dục';
      } else if (lower.contains('tiệc') ||
          lower.contains('sinh nhật') ||
          lower.contains('cưới') ||
          lower.contains('bạn')) {
        catId = 'social';
        catName = 'Phí giao lưu';
      }

      provider.addExpense(
        categoryId: catId,
        categoryName: catName,
        amount: amount,
        note: raw,
      );
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Đã ghi nhanh: "$raw"'),
        backgroundColor: AppColors.getBrandGreen(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = AppColors.getBgColor(context);
    final inputBg = AppColors.getInputColor(context);
    final brandG = AppColors.getBrandGreen(context);
    final textP = AppColors.getTextPrimaryColor(context);
    final textS = AppColors.getTextSecondaryColor(context);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          child: Column(
            children: [
              // Top bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: textP, width: 1.4),
                      ),
                      child: Icon(Icons.close_rounded, size: 18, color: textP),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Bấm Micro để nói (VD: "Bánh mì 25k") hoặc tự nhập bằng phím'),
                        ),
                      );
                    },
                    icon: Icon(Icons.help_outline_rounded, color: textP, size: 24),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Text(
                'Bạn muốn ghi lại\ngiao dịch gì hôm nay',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: brandG,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 28),

              // Sóng âm thanh
              SizedBox(
                height: 78,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, _) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_baseHeights.length, (index) {
                        final phase = (index % 3 == 0)
                            ? _waveController.value
                            : (1.0 - _waveController.value);
                        final factor = _isListening ? (0.65 + 0.45 * phase) : 0.75;
                        final h = (_baseHeights[index] * factor).clamp(14.0, 74.0);
                        return Container(
                          width: 4.5,
                          height: h,
                          margin: const EdgeInsets.symmetric(horizontal: 3.5),
                          decoration: BoxDecoration(
                            color: _isListening ? brandG : const Color(0xFF9BA79C),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),

              const SizedBox(height: 28),

              // Khung nội dung
              Container(
                width: double.infinity,
                height: 145,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: inputBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        onChanged: (_) => setState(() {}),
                        maxLines: null,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: textP,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: _isListening ? 'Đang lắng nghe...' : 'Ví dụ: Ăn trưa 150k ...',
                          hintStyle: TextStyle(
                            fontStyle: FontStyle.italic,
                            color: textS,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ),
                    if (_textController.text.trim().isNotEmpty)
                      Align(
                        alignment: Alignment.bottomRight,
                        child: ElevatedButton(
                          onPressed: _parseAndSaveVoice,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brandG,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Lưu giao dịch', style: TextStyle(fontSize: 12.5)),
                        ),
                      ),
                  ],
                ),
              ),

              const Spacer(),

              // Nút Mic
              GestureDetector(
                onTap: _toggleMic,
                child: Container(
                  width: 78,
                  height: 78,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening ? brandG.withValues(alpha: 0.3) : const Color(0xFFC8D0C6),
                    boxShadow: [
                      BoxShadow(
                        color: brandG.withValues(alpha: 0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _isListening ? AppColors.expenseRed : brandG,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _isListening ? 'Đang thu âm... (Chạm để dừng)' : 'Chạm vào mic để thu âm tiếng Việt',
                style: TextStyle(fontSize: 12, color: textS),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
