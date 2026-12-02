import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/repo.dart';
import 'library.dart';
import 'matches.dart';
import 'more.dart';
import 'widgets.dart';

class _HomeData {
  final List<Game> live, today;
  final List<Media> channels, movies, series, shows;
  _HomeData(this.live, this.today, this.channels, this.movies, this.series,
      this.shows);
}

Future<_HomeData> _load() async {
  final n = DateTime.now();
  final d0 = DateTime(n.year, n.month, n.day);
  final r = await Future.wait<Object>([
    Repo.games(status: 'live'),
    Repo.games(from: d0, to: d0.add(const Duration(days: 1))),
    Repo.media('channel', limit: 30),
    Repo.media('movie', limit: 20, newest: true),
    Repo.media('series', limit: 20, newest: true),
    Repo.media('show', limit: 20, newest: true),
  ]);
  return _HomeData(
    r[0] as List<Game>,
    r[1] as List<Game>,
    r[2] as List<Media>,
    r[3] as List<Media>,
    r[4] as List<Media>,
    r[5] as List<Media>,
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Widget _rail(String title, List<Media> items, double w, double h,
      {bool logo = false}) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(title),
      SizedBox(
        height: h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) => SizedBox(
            width: w,
            child: MediaCard(
                m: items[i], logo: logo, onTap: () => openMedia(c, items[i])),
          ),
        ),
      ),
    ]);
  }

  Widget _games(String title, List<Game> gs) {
    if (gs.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(title),
      SizedBox(
        height: 175,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: gs.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => SizedBox(width: 290, child: GameCard(g: gs[i])),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Icon(Icons.live_tv, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          const Text('SAH TV PRO',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
        ]),
        actions: [
          IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchPage()))),
          IconButton(
              icon: const Icon(Icons.favorite),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FavoritesPage()))),
        ],
      ),
      body: FutureView<_HomeData>(
        load: _load,
        builder: (c, d) {
          final empty = d.live.isEmpty &&
              d.today.isEmpty &&
              d.channels.isEmpty &&
              d.movies.isEmpty &&
              d.series.isEmpty &&
              d.shows.isEmpty;
          if (empty) {
            return const EmptyBox(
                'لا يوجد محتوى بعد.\nأضف القنوات والمباريات من المزيد > لوحة التحكم.');
          }
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              _games('مباريات مباشرة الآن', d.live),
              _games('مباريات اليوم', d.today),
              _rail('القنوات', d.channels, 110, 120, logo: true),
              _rail('أحدث الأفلام', d.movies, 115, 190),
              _rail('أحدث المسلسلات', d.series, 115, 190),
              _rail('ترفيه ومنوعات', d.shows, 170, 150),
            ],
          );
        },
      ),
    );
  }
}
