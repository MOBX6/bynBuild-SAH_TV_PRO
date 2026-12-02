import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/models.dart';
import '../core/repo.dart';
import 'player.dart';
import 'widgets.dart';

void openGame(BuildContext context, Game g) {
  final u = g.url;
  if (u == null) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد بث لهذه المباراة حالياً')));
    return;
  }
  Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => PlayerPage(title: '${g.home} × ${g.away}', url: u)));
}

class GameCard extends StatelessWidget {
  final Game g;
  const GameCard({super.key, required this.g});

  Widget _team(String name, String? logo) => Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
              width: 44,
              height: 44,
              child: netImage(logo, fit: BoxFit.contain, icon: Icons.shield)),
          const SizedBox(height: 4),
          Text(name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final live = g.status == 'live';
    final done = g.status == 'finished';
    final mid = (live || done)
        ? '${g.hs ?? 0} - ${g.aw ?? 0}'
        : DateFormat('HH:mm').format(g.kickoff);
    final label = live ? 'مباشر' : (done ? 'انتهت' : 'لم تبدأ');
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: InkWell(
        onTap: () => openGame(context, g),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (g.tournament != null)
              Text(g.tournament!,
                  style: const TextStyle(fontSize: 11.5, color: Colors.white60)),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _team(g.home, g.homeLogo),
              SizedBox(
                width: 84,
                child: Column(children: [
                  const SizedBox(height: 8),
                  Text(mid,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: live ? Colors.red : Colors.white12,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(label, style: const TextStyle(fontSize: 11)),
                  ),
                ]),
              ),
              _team(g.away, g.awayLogo),
            ]),
            if (g.url != null && !done)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.play_circle_fill, size: 18),
                  SizedBox(width: 4),
                  Text('شاهد البث', style: TextStyle(fontSize: 12)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

class MatchesPage extends StatelessWidget {
  const MatchesPage({super.key});

  static DateTime get _d0 {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('المباريات'),
            bottom: const TabBar(tabs: [
              Tab(text: 'مباشر الآن'),
              Tab(text: 'اليوم'),
              Tab(text: 'غداً'),
            ]),
          ),
          body: TabBarView(children: [
            _Tab(
                load: () => Repo.games(status: 'live'),
                empty: 'لا توجد مباريات مباشرة الآن'),
            _Tab(
                load: () =>
                    Repo.games(from: _d0, to: _d0.add(const Duration(days: 1))),
                empty: 'لا توجد مباريات اليوم'),
            _Tab(
                load: () => Repo.games(
                    from: _d0.add(const Duration(days: 1)),
                    to: _d0.add(const Duration(days: 2))),
                empty: 'لا توجد مباريات غداً'),
          ]),
        ),
      );
}

class _Tab extends StatelessWidget {
  final Future<List<Game>> Function() load;
  final String empty;
  const _Tab({required this.load, required this.empty});

  @override
  Widget build(BuildContext context) => FutureView<List<Game>>(
        load: load,
        builder: (c, gs) {
          if (gs.isEmpty) return EmptyBox(empty);
          final groups = <String, List<Game>>{};
          for (final g in gs) {
            groups.putIfAbsent(g.tournament ?? 'مباريات أخرى', () => []).add(g);
          }
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            children: [
              for (final e in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
                  child: Text(e.key,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                for (final g in e.value) GameCard(g: g),
              ],
            ],
          );
        },
      );
}
