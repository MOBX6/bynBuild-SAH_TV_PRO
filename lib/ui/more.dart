import 'dart:async';
import 'package:flutter/material.dart';
import '../core/config.dart';
import '../core/models.dart';
import '../core/repo.dart';
import 'admin.dart';
import 'library.dart';
import 'widgets.dart';

const _kindLabel = {
  'channel': 'قناة',
  'movie': 'فيلم',
  'series': 'مسلسل',
  'show': 'ترفيه',
};

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المزيد')),
        body: ListView(children: [
          ListTile(
            leading: const Icon(Icons.favorite),
            title: const Text('المفضلة'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const FavoritesPage())),
          ),
          ListTile(
            leading: const Icon(Icons.search),
            title: const Text('بحث في كل المحتوى'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchPage())),
          ),
          ListTile(
            leading: const Icon(Icons.admin_panel_settings),
            title: const Text('لوحة التحكم'),
            subtitle: const Text('إضافة وتعديل وحذف المحتوى'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminPage())),
          ),
          ListTile(
            leading: const Icon(Icons.settings_ethernet),
            title: const Text('تغيير إعدادات الاتصال'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('تغيير الاتصال'),
                  content: const Text(
                      'سيتم مسح بيانات الاتصال المحفوظة. أغلق التطبيق وافتحه من جديد لإدخالها.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('إلغاء')),
                    FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('متابعة')),
                  ],
                ),
              );
              if (ok == true) await Cfg.clear();
            },
          ),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'SAH TV PRO',
            applicationVersion: '1.0.0',
            child: Text('عن التطبيق'),
          ),
        ]),
      );
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المفضلة')),
        body: ListenableBuilder(
          listenable: Favs.i,
          builder: (_, __) => FutureView<List<Media>>(
            key: ValueKey(Favs.i.ids.join(',')),
            load: () => Repo.byIds(Favs.i.ids.toList()),
            builder: (c, items) => items.isEmpty
                ? const EmptyBox('لا توجد عناصر في المفضلة بعد')
                : mediaGrid(c, items),
          ),
        ),
      );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  Timer? _t;
  Future<List<Media>>? _f;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _on(String s) {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 400), () {
      final t = s.trim();
      setState(() => _f = t.length < 2 ? null : Repo.search(t));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: TextField(
            autofocus: true,
            onChanged: _on,
            decoration: const InputDecoration(
                hintText: 'ابحث عن قناة أو فيلم أو مسلسل...',
                border: InputBorder.none),
          ),
        ),
        body: _f == null
            ? const Center(child: Text('اكتب حرفين على الأقل للبحث'))
            : FutureBuilder<List<Media>>(
                future: _f,
                builder: (c, s) {
                  if (s.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (s.hasError) {
                    return const Center(child: Text('تعذّر البحث. تحقق من الاتصال'));
                  }
                  final r = s.data!;
                  if (r.isEmpty) return const Center(child: Text('لا توجد نتائج'));
                  return ListView.builder(
                    itemCount: r.length,
                    itemBuilder: (c, i) => ListTile(
                      leading: SizedBox(
                          width: 48,
                          height: 48,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: netImage(r[i].image))),
                      title: Text(r[i].title),
                      subtitle: Text(_kindLabel[r[i].kind] ?? ''),
                      onTap: () => openMedia(c, r[i]),
                    ),
                  );
                },
              ),
      );
}
