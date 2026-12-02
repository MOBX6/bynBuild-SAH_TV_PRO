import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/repo.dart';
import 'widgets.dart';

class F {
  final String key, label, type;
  final bool req;
  final Map<String, String>? opts;
  const F(this.key, this.label,
      {this.type = 'text', this.req = false, this.opts});
}

List<F> mediaFields({required bool url}) => [
      F('title', 'العنوان', req: true),
      F('image', 'رابط الصورة / الشعار'),
      F('url', 'رابط البث (m3u8 / mp4)', req: url),
      F('category', 'التصنيف'),
      F('country', 'الدولة'),
      F('description', 'الوصف'),
      F('year', 'السنة', type: 'int'),
      F('sort', 'الترتيب', type: 'int'),
    ];

final episodeFields = [
  F('season', 'الموسم', type: 'int', req: true),
  F('episode', 'رقم الحلقة', type: 'int', req: true),
  F('title', 'عنوان الحلقة'),
  F('url', 'رابط البث', req: true),
];

final matchFields = [
  F('home', 'الفريق الأول', req: true),
  F('away', 'الفريق الثاني', req: true),
  F('home_logo', 'شعار الفريق الأول'),
  F('away_logo', 'شعار الفريق الثاني'),
  F('tournament', 'البطولة'),
  F('kickoff', 'موعد المباراة', type: 'datetime', req: true),
  F('status', 'الحالة', type: 'select', opts: const {
    'upcoming': 'لم تبدأ',
    'live': 'مباشرة',
    'finished': 'انتهت',
  }),
  F('home_score', 'نتيجة الأول', type: 'int'),
  F('away_score', 'نتيجة الثاني', type: 'int'),
  F('url', 'رابط البث'),
];

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  @override
  Widget build(BuildContext context) {
    if (db.auth.currentSession == null) {
      return _Login(onOk: () => setState(() {}));
    }
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة التحكم'),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await db.auth.signOut();
                if (mounted) setState(() {});
              },
            ),
          ],
          bottom: const TabBar(isScrollable: true, tabs: [
            Tab(text: 'القنوات'),
            Tab(text: 'الأفلام'),
            Tab(text: 'المسلسلات'),
            Tab(text: 'الترفيه'),
            Tab(text: 'المباريات'),
          ]),
        ),
        body: TabBarView(children: [
          _mediaList('channel', true),
          _mediaList('movie', true),
          _mediaList('series', false),
          _mediaList('show', true),
          AdminList(
            table: 'matches',
            fixed: const {},
            fields: matchFields,
            orderBy: 'kickoff',
            asc: false,
            titleOf: (r) => '${r['home']} × ${r['away']}',
            subOf: (r) =>
                '${r['tournament'] ?? ''} • ${_local(r['kickoff'])}',
          ),
        ]),
      ),
    );
  }

  Widget _mediaList(String kind, bool urlReq) => AdminList(
        table: 'media',
        fixed: {'kind': kind},
        fields: mediaFields(url: urlReq),
        orderBy: 'created_at',
        asc: false,
        titleOf: (r) => '${r['title']}',
        subOf: (r) => '${r['category'] ?? ''}',
        extra: kind == 'series'
            ? (ctx, r) => IconButton(
                  tooltip: 'الحلقات',
                  icon: const Icon(Icons.video_library),
                  onPressed: () => Navigator.push(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => AdminList(
                        table: 'episodes',
                        fixed: {'series_id': r['id']},
                        fields: episodeFields,
                        orderBy: 'created_at',
                        asc: true,
                        barTitle: 'حلقات ${r['title']}',
                        titleOf: (e) =>
                            'الموسم ${e['season']} - الحلقة ${e['episode']}',
                        subOf: (e) => '${e['title'] ?? ''}',
                      ),
                    ),
                  ),
                )
            : null,
      );
}

String _local(dynamic v) {
  if (v == null) return '';
  return DateFormat('yyyy-MM-dd HH:mm')
      .format(DateTime.parse(v.toString()).toLocal());
}

class _Login extends StatefulWidget {
  final VoidCallback onOk;
  const _Login({required this.onOk});
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> {
  final _e = TextEditingController();
  final _p = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await db.auth
          .signInWithPassword(email: _e.text.trim(), password: _p.text);
      widget.onOk();
    } on AuthException catch (e) {
      setState(() => _err = 'فشل تسجيل الدخول: ${e.message}');
    } catch (_) {
      setState(() => _err = 'تعذّر الاتصال');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('دخول المدير')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: _e,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _p,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                      labelText: 'كلمة المرور', border: OutlineInputBorder()),
                ),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_err!,
                        style: const TextStyle(color: Colors.redAccent)),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                      onPressed: _busy ? null : _go,
                      child: const Text('دخول')),
                ),
              ]),
            ),
          ),
        ),
      );
}

class AdminList extends StatefulWidget {
  final String table, orderBy;
  final bool asc;
  final String? barTitle;
  final Map<String, dynamic> fixed;
  final List<F> fields;
  final String Function(Map<String, dynamic>) titleOf, subOf;
  final Widget Function(BuildContext, Map<String, dynamic>)? extra;
  const AdminList({
    super.key,
    required this.table,
    required this.fixed,
    required this.fields,
    required this.orderBy,
    required this.asc,
    required this.titleOf,
    required this.subOf,
    this.barTitle,
    this.extra,
  });
  @override
  State<AdminList> createState() => _AdminListState();
}

class _AdminListState extends State<AdminList> {
  late Future<List<Map<String, dynamic>>> _f;

  @override
  void initState() {
    super.initState();
    _f = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    var q = db.from(widget.table).select();
    widget.fixed.forEach((k, v) {
      q = q.eq(k, v as Object);
    });
    final r = await q.order(widget.orderBy, ascending: widget.asc).limit(500);
    return List<Map<String, dynamic>>.from(r);
  }

  void _reload() => setState(() => _f = _load());

  Future<void> _edit(Map<String, dynamic>? row) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditPage(
            table: widget.table,
            fields: widget.fields,
            fixed: widget.fixed,
            row: row),
      ),
    );
    if (ok == true) _reload();
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف'),
        content: Text('هل تريد حذف "${widget.titleOf(row)}"؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('حذف')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await db.from(widget.table).delete().eq('id', row['id'] as Object);
      _reload();
    } on PostgrestException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذّر الحذف: ${e.message}')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            widget.barTitle == null ? null : AppBar(title: Text(widget.barTitle!)),
        floatingActionButton: FloatingActionButton(
            onPressed: () => _edit(null), child: const Icon(Icons.add)),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.hasError) return ErrorBox(onRetry: _reload);
            final rows = s.data!;
            if (rows.isEmpty) return const EmptyBox('لا توجد عناصر. اضغط + للإضافة');
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: rows.length,
              itemBuilder: (c, i) {
                final r = rows[i];
                final img = r['image'] ?? r['home_logo'];
                return ListTile(
                  leading: SizedBox(
                    width: 44,
                    height: 44,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: netImage(img?.toString()),
                    ),
                  ),
                  title: Text(widget.titleOf(r),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(widget.subOf(r),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => _edit(r),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (widget.extra != null) widget.extra!(c, r),
                    IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(r)),
                  ]),
                );
              },
            );
          },
        ),
      );
}

class EditPage extends StatefulWidget {
  final String table;
  final List<F> fields;
  final Map<String, dynamic> fixed;
  final Map<String, dynamic>? row;
  const EditPage(
      {super.key,
      required this.table,
      required this.fields,
      required this.fixed,
      this.row});
  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  final _form = GlobalKey<FormState>();
  final _c = <String, TextEditingController>{};
  final _dt = <String, DateTime?>{};
  final _sel = <String, String?>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final r = widget.row;
    for (final f in widget.fields) {
      final v = r?[f.key];
      if (f.type == 'datetime') {
        final d = v == null ? null : DateTime.parse(v.toString()).toLocal();
        _dt[f.key] = d;
        _c[f.key] = TextEditingController(
            text: d == null ? '' : DateFormat('yyyy-MM-dd HH:mm').format(d));
      } else if (f.type == 'select') {
        _sel[f.key] = v?.toString() ?? f.opts!.keys.first;
      } else {
        _c[f.key] = TextEditingController(text: v?.toString() ?? '');
      }
    }
  }

  Future<void> _pickDt(String key) async {
    final now = _dt[key] ?? DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100));
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(now));
    if (t == null) return;
    final v = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    setState(() {
      _dt[key] = v;
      _c[key]!.text = DateFormat('yyyy-MM-dd HH:mm').format(v);
    });
  }

  bool _isLink(String k) => k == 'url' || k == 'image' || k.endsWith('logo');

  Widget _field(F f) {
    switch (f.type) {
      case 'select':
        return DropdownButtonFormField<String>(
          value: _sel[f.key],
          decoration: InputDecoration(labelText: f.label),
          items: [
            for (final e in f.opts!.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => _sel[f.key] = v,
        );
      case 'datetime':
        return TextFormField(
          controller: _c[f.key],
          readOnly: true,
          decoration: InputDecoration(
              labelText: f.label, suffixIcon: const Icon(Icons.event)),
          validator: (v) =>
              f.req && (v == null || v.isEmpty) ? 'مطلوب' : null,
          onTap: () => _pickDt(f.key),
        );
      default:
        final link = _isLink(f.key);
        return TextFormField(
          controller: _c[f.key],
          textDirection: link ? TextDirection.ltr : null,
          keyboardType: f.type == 'int'
              ? TextInputType.number
              : (link ? TextInputType.url : TextInputType.text),
          minLines: f.key == 'description' ? 2 : 1,
          maxLines: f.key == 'description' ? 4 : 1,
          decoration: InputDecoration(labelText: f.label),
          validator: (v) {
            final t = (v ?? '').trim();
            if (f.req && t.isEmpty) return 'مطلوب';
            if (t.isNotEmpty && link && !t.startsWith('http')) {
              return 'يجب أن يبدأ الرابط بـ http';
            }
            if (t.isNotEmpty && f.type == 'int' && int.tryParse(t) == null) {
              return 'رقم غير صحيح';
            }
            return null;
          },
        );
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final p = <String, dynamic>{...widget.fixed};
    for (final f in widget.fields) {
      switch (f.type) {
        case 'int':
          p[f.key] = int.tryParse(_c[f.key]!.text.trim());
          break;
        case 'datetime':
          p[f.key] = _dt[f.key]?.toUtc().toIso8601String();
          break;
        case 'select':
          p[f.key] = _sel[f.key];
          break;
        default:
          final t = _c[f.key]!.text.trim();
          p[f.key] = t.isEmpty ? null : t;
      }
    }
    setState(() => _busy = true);
    try {
      if (widget.row == null) {
        p.removeWhere((k, v) => v == null);
        await db.from(widget.table).insert(p);
      } else {
        await db
            .from(widget.table)
            .update(p)
            .eq('id', widget.row!['id'] as Object);
      }
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('تعذّر الحفظ (تأكد أنك مدير): ${e.message}')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذّر الاتصال')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(widget.row == null ? 'إضافة' : 'تعديل'),
            actions: [
              TextButton(
                  onPressed: _busy ? null : _save, child: const Text('حفظ')),
            ]),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final f in widget.fields)
                Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _field(f)),
              if (_busy) const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      );
}
