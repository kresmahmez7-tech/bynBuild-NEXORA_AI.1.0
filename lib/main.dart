import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFF080B14);
const panel = Color(0xFF111827);
const accent = Color(0xFF8B7CFF);
const cyan = Color(0xFF4DD8E8);

void main() => runApp(const NexoraApp());

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'NEXORA AI',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
      useMaterial3: true,
      fontFamily: 'Roboto',
    ),
    home: const HomePage(),
  );
}

class ChatMessage {
  final String text;
  final bool user;
  const ChatMessage(this.text, this.user);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  final messages = <ChatMessage>[];
  String mode = 'محادثة';
  String serverUrl = '';
  bool busy = false;
  bool showSettings = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => serverUrl = p.getString('server_url') ?? '');
  }

  Future<void> _settings() async {
    final c = TextEditingController(text: serverUrl);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title: const Text('إعداد الاتصال'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('ضع رابط سيرفر NEXORA الخاص بك بعد نشره على Hugging Face Spaces.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 14),
          TextField(controller: c, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'رابط السيرفر', hintText: 'https://your-space.hf.space')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('حفظ')),
        ],
      ),
    );
    if (value != null) {
      final p = await SharedPreferences.getInstance();
      await p.setString('server_url', value.replaceAll(RegExp(r'/+$'), ''));
      if (mounted) setState(() => serverUrl = value.replaceAll(RegExp(r'/+$'), ''));
    }
  }

  Future<void> _send() async {
    final prompt = controller.text.trim();
    if (prompt.isEmpty || busy) return;
    if (serverUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اربط سيرفر NEXORA أولاً من الإعدادات.')));
      return;
    }
    controller.clear();
    setState(() { messages.add(ChatMessage(prompt, true)); busy = true; });
    _toBottom();
    try {
      final response = await http.post(
        Uri.parse('$serverUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': prompt, 'mode': mode}),
      ).timeout(const Duration(seconds: 120));
      if (response.statusCode != 200) {
        throw Exception('السيرفر رجّع خطأ ${response.statusCode}');
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final answer = (data['reply'] ?? '').toString();
      if (answer.isEmpty) throw Exception('السيرفر رجّع إجابة فارغة.');
      if (mounted) setState(() => messages.add(ChatMessage(answer, false)));
    } catch (e) {
      if (mounted) setState(() => messages.add(ChatMessage('تعذر الاتصال بالسيرفر: $e\nتأكد من رابط السيرفر والإنترنت، ثم حاول مرة أخرى.', false)));
    } finally {
      if (mounted) setState(() => busy = false);
      _toBottom();
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() { controller.dispose(); scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [accent, cyan]),
              boxShadow: [BoxShadow(color: accent.withOpacity(.28), blurRadius: 18)],
            ), child: const Icon(Icons.auto_awesome_rounded, color: Colors.white)),
            const SizedBox(width: 11),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('NEXORA AI', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
              Text('ذكاء اصطناعي يتطور معك', style: TextStyle(fontSize: 11, color: Colors.white54)),
            ])),
            IconButton(onPressed: _settings, icon: const Icon(Icons.tune_rounded, color: Colors.white70)),
          ]),
        ),
        Container(height: 1, color: Colors.white.withOpacity(.06)),
        Expanded(child: messages.isEmpty ? _welcome() : ListView.builder(
          controller: scroll, padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          itemCount: messages.length + (busy ? 1 : 0),
          itemBuilder: (context, i) {
            if (i == messages.length) return const _Typing();
            final m = messages[i];
            return Align(
              alignment: m.user ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .84),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: m.user ? const Color(0xFF28234B) : panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: m.user ? accent.withOpacity(.28) : Colors.white.withOpacity(.06)),
                ),
                child: SelectableText(m.text, textDirection: TextDirection.rtl, style: const TextStyle(height: 1.55, fontSize: 14)),
              ),
            );
          },
        )),
        _composer(),
      ])),
    );
  }

  Widget _welcome() => Center(child: SingleChildScrollView(padding: const EdgeInsets.all(26), child: Column(children: [
    Container(width: 82, height: 82, decoration: BoxDecoration(
      shape: BoxShape.circle, gradient: const LinearGradient(colors: [accent, cyan]),
      boxShadow: [BoxShadow(color: accent.withOpacity(.25), blurRadius: 35)],
    ), child: const Icon(Icons.auto_awesome, size: 38, color: Colors.white)),
    const SizedBox(height: 22),
    const Text('أهلاً بك في NEXORA', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
    const SizedBox(height: 9),
    const Text('مساحة واحدة للتفكير والابتكار والإنجاز.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.6)),
    const SizedBox(height: 26),
    Wrap(spacing: 9, runSpacing: 9, alignment: WrapAlignment.center, children: [
      _suggestion(Icons.chat_bubble_outline, 'اسأل أي سؤال'),
      _suggestion(Icons.code, 'ساعدني في البرمجة'),
      _suggestion(Icons.lightbulb_outline, 'اقترح فكرة مشروع'),
    ]),
    const SizedBox(height: 26),
    if (serverUrl.isEmpty) TextButton.icon(onPressed: _settings, icon: const Icon(Icons.link), label: const Text('إعداد اتصال السيرفر')),
  ])));

  Widget _suggestion(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(.07))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: cyan), const SizedBox(width: 7), Text(text, style: const TextStyle(fontSize: 12))]),
  );

  Widget _composer() => Container(
    padding: const EdgeInsets.fromLTRB(13, 10, 13, 14),
    decoration: BoxDecoration(color: const Color(0xFF0D1220), border: Border(top: BorderSide(color: Colors.white.withOpacity(.06)))),
    child: Column(children: [
      Row(children: [
        _mode('محادثة'), const SizedBox(width: 7), _mode('برمجة'),
        const Spacer(),
        Text(serverUrl.isEmpty ? 'السيرفر غير مربوط' : 'متصل بالرابط المحفوظ', style: TextStyle(fontSize: 10, color: serverUrl.isEmpty ? Colors.orangeAccent : Colors.greenAccent)),
      ]),
      const SizedBox(height: 9),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: TextField(
          controller: controller, minLines: 1, maxLines: 5, textDirection: TextDirection.rtl,
          onSubmitted: (_) => _send(),
          decoration: InputDecoration(
            hintText: 'اكتب رسالتك إلى NEXORA...',
            filled: true, fillColor: panel,
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
          ),
        )),
        const SizedBox(width: 8),
        Container(height: 48, width: 48, decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16), gradient: const LinearGradient(colors: [accent, Color(0xFF6356D9)]),
        ), child: IconButton(onPressed: busy ? null : _send, icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white))),
      ]),
      const SizedBox(height: 6),
      const Text('قد يخطئ الذكاء الاصطناعي؛ راجع المعلومات المهمة.', style: TextStyle(fontSize: 10, color: Colors.white38)),
    ]),
  );

  Widget _mode(String label) => ChoiceChip(
    label: Text(label, style: const TextStyle(fontSize: 11)),
    selected: mode == label,
    onSelected: (_) => setState(() => mode = label),
    selectedColor: accent.withOpacity(.25),
    side: BorderSide(color: mode == label ? accent.withOpacity(.6) : Colors.white12),
    visualDensity: VisualDensity.compact,
  );
}

class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context) => const Align(alignment: Alignment.centerLeft, child: Padding(
    padding: EdgeInsets.all(14), child: Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: cyan)),
      SizedBox(width: 10), Text('NEXORA يفكر...', style: TextStyle(color: Colors.white60, fontSize: 12)),
    ]),
  ));
}
