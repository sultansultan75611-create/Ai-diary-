import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

const bg = Color(0xFF090A12);
const surface = Color(0xFF151725);
const accent = Color(0xFF9B87FF);
const muted = Color(0xFF9CA0B5);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AIDiaryApp());
}

class AIDiaryApp extends StatelessWidget {
  const AIDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Diary',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          surface: surface,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          hintStyle: const TextStyle(color: muted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const DiaryHome(),
    );
  }
}

class DiaryEntry {
  final String id;
  final String title;
  final String body;
  final String mood;
  final DateTime createdAt;

  const DiaryEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.mood,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'mood': mood,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    mood: json['mood'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class DiaryStore {
  static const _key = 'ai_diary_entries_v1';

  static Future<List<DiaryEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => DiaryEntry.fromJson(
              Map<String, dynamic>.from(item as Map)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<DiaryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }
}

class DiaryHome extends StatefulWidget {
  const DiaryHome({super.key});

  @override
  State<DiaryHome> createState() => _DiaryHomeState();
}

class _DiaryHomeState extends State<DiaryHome> {
  List<DiaryEntry> entries = [];
  bool loading = true;
  String query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await DiaryStore.load();
    if (!mounted) return;
    setState(() {
      entries = loaded;
      loading = false;
    });
  }

  Future<void> _saveEntry(DiaryEntry entry) async {
    final index = entries.indexWhere((e) => e.id == entry.id);
    setState(() {
      if (index >= 0) {
        entries[index] = entry;
      } else {
        entries.insert(0, entry);
      }
      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
    await DiaryStore.save(entries);
  }

  Future<void> _deleteEntry(DiaryEntry entry) async {
    setState(() => entries.removeWhere((e) => e.id == entry.id));
    await DiaryStore.save(entries);
  }

  List<DiaryEntry> get filtered {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return entries;
    return entries.where((e) =>
      e.title.toLowerCase().contains(q) ||
      e.body.toLowerCase().contains(q) ||
      e.mood.toLowerCase().contains(q)
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE, d MMMM').format(DateTime.now());
    return Scaffold(
      body: SafeArea(
        child: loading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44, height: 44,
                              decoration: BoxDecoration(
                                color: accent.withOpacity(.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.auto_awesome,
                                  color: accent),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('AI DIARY',
                                    style: TextStyle(
                                      letterSpacing: 2.2,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15)),
                                  Text('Your private space',
                                    style: TextStyle(color: muted, fontSize: 12)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'About',
                              onPressed: () => showAboutDialog(
                                context: context,
                                applicationName: 'AI Diary',
                                applicationVersion: '1.0.0',
                                children: const [
                                  Text('A simple personal journal stored locally on this device.')
                                ],
                              ),
                              icon: const Icon(Icons.info_outline, color: muted),
                            )
                          ],
                        ),
                        const SizedBox(height: 30),
                        Text(today.toUpperCase(),
                          style: const TextStyle(
                            color: accent, letterSpacing: 1.8,
                            fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 9),
                        const Text('Make space for\nyour thoughts.',
                          style: TextStyle(
                            fontSize: 32, height: 1.15,
                            fontWeight: FontWeight.w800)),
                        const SizedBox(height: 18),
                        _promptCard(),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            const Expanded(
                              child: Text('Your journal',
                                style: TextStyle(fontSize: 20,
                                  fontWeight: FontWeight.bold))),
                            Text('${entries.length} entries',
                              style: const TextStyle(color: muted, fontSize: 12))
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          onChanged: (v) => setState(() => query = v),
                          decoration: const InputDecoration(
                            hintText: 'Search your memories...',
                            prefixIcon: Icon(Icons.search, color: muted),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyState(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    sliver: SliverList.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) =>
                        _entryCard(filtered[index]),
                    ),
                  ),
              ],
            ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.edit_rounded),
        label: const Text('New entry',
          style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _promptCard() {
    const prompts = [
      'What is one thing you want to remember about today?',
      'What made you feel grateful recently?',
      'What is taking up space in your mind right now?',
      'What is one small step you can take toward a goal?',
      'What did you learn about yourself today?',
    ];
    final prompt = prompts[DateTime.now().day % prompts.length];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF292044), Color(0xFF171A2B)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withOpacity(.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.lightbulb_outline, color: accent, size: 17),
            SizedBox(width: 7),
            Text('TODAY’S REFLECTION',
              style: TextStyle(color: accent, fontSize: 10,
                letterSpacing: 1.4, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 12),
          Text(prompt, style: const TextStyle(
            fontSize: 16, height: 1.4, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _openEditor(initialBody: '$prompt\n\n'),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Write about it', style: TextStyle(
                color: accent, fontWeight: FontWeight.bold)),
              SizedBox(width: 6),
              Icon(Icons.arrow_forward, size: 16, color: accent),
            ]),
          )
        ],
      ),
    );
  }

  Widget _entryCard(DiaryEntry entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(.045)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openEditor(existing: entry),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(entry.mood, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(DateFormat('d MMM yyyy • h:mm a').format(entry.createdAt),
                  style: const TextStyle(color: muted, fontSize: 11)),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete entry',
                  onPressed: () => _confirmDelete(entry),
                  icon: const Icon(Icons.delete_outline, size: 19, color: muted),
                )
              ]),
              Text(entry.title.isEmpty ? 'Untitled entry' : entry.title,
                style: const TextStyle(fontSize: 16,
                  fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(entry.body, maxLines: 3, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, height: 1.45)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.menu_book_rounded, size: 48, color: accent.withOpacity(.8)),
        const SizedBox(height: 14),
        const Text('Your story starts here',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 7),
        const Text('Create your first entry and give your thoughts a place to live.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, height: 1.4)),
      ]),
    ),
  );

  Future<void> _confirmDelete(DiaryEntry entry) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        title: const Text('Delete this entry?'),
        content: const Text('This entry will be removed from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (yes == true) await _deleteEntry(entry);
  }

  Future<void> _openEditor({DiaryEntry? existing, String initialBody = ''}) async {
    final result = await Navigator.push<DiaryEntry>(
      context,
      MaterialPageRoute(builder: (_) => EntryEditor(
        existing: existing, initialBody: initialBody)),
    );
    if (result != null) await _saveEntry(result);
  }
}

class EntryEditor extends StatefulWidget {
  final DiaryEntry? existing;
  final String initialBody;
  const EntryEditor({super.key, this.existing, this.initialBody = ''});

  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  late final TextEditingController titleController;
  late final TextEditingController bodyController;
  String mood = '🙂';
  static const moods = ['😊', '🙂', '😌', '😔', '😤', '🤩'];

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.existing?.title ?? '');
    bodyController = TextEditingController(
      text: widget.existing?.body ?? widget.initialBody);
    mood = widget.existing?.mood ?? '🙂';
  }

  @override
  void dispose() {
    titleController.dispose();
    bodyController.dispose();
    super.dispose();
  }

  void _save() {
    if (bodyController.text.trim().isEmpty &&
        titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write something before saving.')));
      return;
    }
    final entry = DiaryEntry(
      id: widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: titleController.text.trim(),
      body: bodyController.text.trim(),
      mood: mood,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    Navigator.pop(context, entry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        title: Text(widget.existing == null ? 'New entry' : 'Edit entry'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('HOW ARE YOU FEELING?',
              style: TextStyle(color: muted, fontSize: 11,
                letterSpacing: 1.5, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(spacing: 10, children: moods.map((m) {
              final selected = mood == m;
              return ChoiceChip(
                label: Text(m, style: const TextStyle(fontSize: 22)),
                selected: selected,
                onSelected: (_) => setState(() => mood = m),
                selectedColor: accent.withOpacity(.28),
                backgroundColor: surface,
                side: BorderSide(
                  color: selected ? accent : Colors.transparent),
              );
            }).toList()),
            const SizedBox(height: 24),
            TextField(
              controller: titleController,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(
                hintText: 'Give today a title',
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: bodyController,
              minLines: 12,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(fontSize: 16, height: 1.7),
              decoration: const InputDecoration(
                hintText: 'Start writing your thoughts here...',
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface, borderRadius: BorderRadius.circular(14)),
              child: const Row(children: [
                Icon(Icons.lock_outline, color: accent, size: 18),
                SizedBox(width: 10),
                Expanded(child: Text(
                  'Entries are stored on this device in this starter version.',
                  style: TextStyle(color: muted, fontSize: 12))),
              ]),
            )
          ],
        ),
      ),
    );
  }
}
