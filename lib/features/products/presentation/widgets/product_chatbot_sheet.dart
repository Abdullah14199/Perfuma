import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../domain/entities/product_entity.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/config/app_secrets.dart';
import 'product_local_advisor.dart';

const _apiKey = claudeApiKey;

class ProductChatbotSheet extends StatefulWidget {
  final ProductEntity product;
  const ProductChatbotSheet({super.key, required this.product});

  @override
  State<ProductChatbotSheet> createState() => _ProductChatbotSheetState();
}

class _ChatMessage {
  final String text;
  final bool isUser;
  const _ChatMessage({required this.text, required this.isUser});
}

class _ProductChatbotSheetState extends State<ProductChatbotSheet> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _tts = FlutterTts();
  final _stt = stt.SpeechToText();

  final List<_ChatMessage> _messages = [];
  bool _loading = false;
  bool _listening = false;
  bool _sttArabic = true; // voice recognition language: Arabic by default
  int _speakingIndex = -1;
  // Once the Claude API rejects a request (no credits / bad key), skip it for
  // the rest of the session and answer with the free local advisor instead.
  bool _apiUnavailable = false;
  late final ProductLocalAdvisor _localAdvisor;

  @override
  void initState() {
    super.initState();
    _localAdvisor = ProductLocalAdvisor(widget.product);
    _initTts();
    _initStt();
    _messages.add(_ChatMessage(
      text: 'مرحباً! أنا هنا لأجاوب على أسئلتك عن ${widget.product.name}.\n'
          "Hello! I'm here to answer your questions about ${widget.product.name}.",
      isUser: false,
    ));
  }

  void _initTts() async {
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingIndex = -1);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speakingIndex = -1);
    });
  }

  void _initStt() async {
    await _stt.initialize();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _buildSystemPrompt() {
    final p = widget.product;
    return '''You are a helpful perfume advisor for the Perfuma luxury perfume shop.
Answer questions about this specific perfume only. Detect the user's language from their message and always reply in the same language (Arabic or English). Keep responses concise (2-4 sentences).
IMPORTANT: If the question is NOT related to this perfume or perfumes in general, reply with EXACTLY "لا استطيع الرد عن هذا" if the question is in Arabic, or "I can't answer about it" if the question is in English. Do not answer off-topic questions.

Product:
- Name / الاسم: ${p.name}
- Brand / الماركة: ${p.brand}
- Description / الوصف: ${p.description}
- Price / السعر: LE ${p.price.toStringAsFixed(0)} / ${p.price.toStringAsFixed(0)} جنيه
- Category / الفئة: ${p.category}
- Volume / الحجم: ${p.volume}
- Gender / مناسب لـ: ${p.gender} / ${_genderAr(p.gender)}
- Season / الموسم: ${p.season} / ${_seasonAr(p.season)}
- In Stock / متاح: ${p.inStock ? 'Yes / نعم' : 'No / لا'}
- Rating / التقييم: ${p.rating}/5 (${p.reviewCount} reviews / تقييم)
- Strength / قوة الفوحان: ${p.strength} / ${_strengthAr(p.strength)}
- Best Time to Wear / أفضل وقت للاستخدام: ${p.bestTime} / ${_bestTimeAr(p.bestTime)}
- Longevity / مدة الثبات: ${p.longevityRange} hours / ${p.longevityRange} ساعات (varies from person to person depending on skin type / بتختلف من شخص لشخص حسب طبيعة البشرة)
- Top Notes / النوتات العليا: ${p.topNotes.isEmpty ? 'N/A' : p.topNotes.join(', ')}
- Middle Notes / نوتات القلب: ${p.middleNotes.isEmpty ? 'N/A' : p.middleNotes.join(', ')}
- Base Notes / النوتات الأساسية: ${p.baseNotes.isEmpty ? 'N/A' : p.baseNotes.join(', ')}''';
  }

  String _bestTimeAr(String t) {
    switch (t.toLowerCase()) {
      case 'morning':
        return 'الصبح / النهار';
      case 'night':
        return 'بالليل / المساء';
      case 'party':
        return 'السهرات والحفلات';
      default:
        return 'أي وقت';
    }
  }

  String _strengthAr(String s) {
    switch (s.toLowerCase()) {
      case 'strong':
        return 'قوي وثابت';
      case 'light':
        return 'خفيف';
      default:
        return 'متوسط';
    }
  }

  String _genderAr(String g) {
    switch (g) {
      case 'Women':
        return 'النساء';
      case 'Men':
        return 'الرجال';
      default:
        return 'الجنسين';
    }
  }

  String _seasonAr(String s) {
    switch (s.toLowerCase()) {
      case 'summer':
        return 'الصيف';
      case 'winter':
        return 'الشتاء';
      case 'spring':
        return 'الربيع';
      case 'autumn':
      case 'fall':
        return 'الخريف';
      default:
        return 'كل الفصول';
    }
  }

  Future<void> _sendMessage(String text) async {
    final userText = text.trim();
    if (userText.isEmpty || _loading) return;
    _controller.clear();

    // Snapshot history before adding the new user message
    final historySnapshot = List<_ChatMessage>.from(_messages);

    setState(() {
      _messages.add(_ChatMessage(text: userText, isUser: true));
      _loading = true;
    });
    _scrollToBottom();

    // No key or API already known to be unavailable → answer locally for free
    if (_apiKey.isEmpty || _apiUnavailable) {
      _replyLocally(userText);
      return;
    }

    // Build messages: skip initial greeting (index 0), then full history + new message
    final apiMessages = <Map<String, dynamic>>[];
    for (final msg in historySnapshot.skip(1)) {
      apiMessages.add({
        'role': msg.isUser ? 'user' : 'assistant',
        'content': msg.text,
      });
    }
    apiMessages.add({'role': 'user', 'content': userText});

    // Keep last 12 entries to stay within context limits
    final trimmed = apiMessages.length > 12
        ? apiMessages.sublist(apiMessages.length - 12)
        : apiMessages;

    try {
      final response = await http
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'x-api-key': _apiKey,
              'anthropic-version': '2023-06-01',
              'content-type': 'application/json',
            },
            body: jsonEncode({
              'model': 'claude-haiku-4-5',
              'max_tokens': 512,
              'system': _buildSystemPrompt(),
              'messages': trimmed,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final reply = (data['content'] as List).first['text'] as String;
        _addBotMessage(reply);
      } else {
        // API rejected (no credits / bad key) — stop trying it this session
        // and answer with the free local advisor instead.
        _apiUnavailable = true;
        _replyLocally(userText);
      }
    } catch (_) {
      // Network problem — answer locally, but keep trying the API next time.
      _replyLocally(userText);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _replyLocally(String userText) {
    final reply = _localAdvisor.answer(userText);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _messages.add(_ChatMessage(text: reply, isUser: false));
    });
    _scrollToBottom();
  }

  void _addBotMessage(String text) {
    if (!mounted) return;
    setState(() => _messages.add(_ChatMessage(text: text, isUser: false)));
    _scrollToBottom();
  }

  Future<void> _speak(String text, int index) async {
    if (_speakingIndex == index) {
      await _tts.stop();
      setState(() => _speakingIndex = -1);
      return;
    }
    setState(() => _speakingIndex = index);
    final hasArabic = RegExp(r'[؀-ۿ]').hasMatch(text);
    await _tts.setLanguage(hasArabic ? 'ar-EG' : 'en-US');
    await _tts.speak(text);
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    final available = await _stt.initialize(
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
      onStatus: (status) {
        // 'done' / 'notListening' fire when recognition ends on its own
        if (status != 'listening' && mounted) {
          setState(() => _listening = false);
        }
      },
    );
    if (!available) {
      _addBotMessage(
          'Microphone unavailable. Check app permissions.\nالميكروفون غير متاح. تحقق من أذونات التطبيق.');
      return;
    }
    if (!mounted) return;
    setState(() => _listening = true);
    await _stt.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() => _controller.text = result.recognizedWords);
        if (result.finalResult) {
          setState(() => _listening = false);
          // Auto-send what was heard so the user doesn't have to press send
          if (result.recognizedWords.trim().isNotEmpty) {
            _sendMessage(result.recognizedWords);
          }
        }
      },
      listenOptions: stt.SpeechListenOptions(
        localeId: _sttArabic ? 'ar-EG' : 'en-US',
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _tts.stop();
    _stt.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).size.height * 0.12;
    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            _buildHandle(),
            _buildHeader(),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(child: _buildMessageList()),
            const Divider(height: 1, color: AppColors.divider),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHandle() => Center(
        child: Container(
          margin: const EdgeInsets.only(top: 12, bottom: 10),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );

  Widget _buildHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 8, 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.smart_toy_outlined,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ask About This Perfume',
                      style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    widget.product.name,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.primary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );

  Widget _buildMessageList() => ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: _messages.length + (_loading ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == _messages.length) return const _TypingIndicator();
          final msg = _messages[i];
          return _MessageBubble(
            message: msg,
            index: i,
            speakingIndex: _speakingIndex,
            onSpeak: msg.isUser ? null : () => _speak(msg.text, i),
          );
        },
      );

  Widget _buildInputBar() => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 10, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        maxLines: 4,
                        minLines: 1,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _sendMessage,
                        decoration: const InputDecoration(
                          hintText: 'Ask... / اسأل...',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    // Voice language toggle: ع = Arabic, EN = English
                    GestureDetector(
                      onTap: _listening
                          ? null
                          : () => setState(() => _sttArabic = !_sttArabic),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          _sttArabic ? 'ع' : 'EN',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _listening ? Icons.mic : Icons.mic_none,
                        color: _listening
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      onPressed: _toggleListening,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _sendMessage(_controller.text),
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  gradient: AppColors.goldGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      );
}

// ─── Message bubble ───────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;
  final int index;
  final int speakingIndex;
  final VoidCallback? onSpeak;

  const _MessageBubble({
    required this.message,
    required this.index,
    required this.speakingIndex,
    this.onSpeak,
  });

  bool get _isArabic => RegExp(r'[؀-ۿ]').hasMatch(message.text);

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final isSpeaking = speakingIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.smart_toy_outlined,
                  size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.primary
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                  ),
                  child: Text(
                    message.text,
                    textDirection:
                        _isArabic ? TextDirection.rtl : TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isUser
                              ? Colors.white
                              : AppColors.textPrimary,
                          height: 1.55,
                        ),
                  ),
                ),
                if (!isUser && onSpeak != null)
                  GestureDetector(
                    onTap: onSpeak,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5, left: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSpeaking
                                ? Icons.volume_up
                                : Icons.volume_up_outlined,
                            size: 15,
                            color: isSpeaking
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            isSpeaking ? 'Stop' : 'Listen',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  fontSize: 11,
                                  color: isSpeaking
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Typing indicator (three animated dots) ───────────────────────────────────

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_outlined,
                size: 16, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(delay: 0),
                SizedBox(width: 4),
                _Dot(delay: 180),
                SizedBox(width: 4),
                _Dot(delay: 360),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _anim = Tween<double>(begin: 0.25, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: const CircleAvatar(
        radius: 4,
        backgroundColor: AppColors.textSecondary,
      ),
    );
  }
}
