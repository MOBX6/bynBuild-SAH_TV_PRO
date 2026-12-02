String? _s(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class Media {
  final String id, kind, title;
  final String? image, url, category, country, description;
  final int? year;
  Media.fromJson(Map<String, dynamic> j)
      : id = j['id'].toString(),
        kind = (j['kind'] ?? '').toString(),
        title = (j['title'] ?? '').toString(),
        image = _s(j['image']),
        url = _s(j['url']),
        category = _s(j['category']),
        country = _s(j['country']),
        description = _s(j['description']),
        year = j['year'] as int?;
}

class Episode {
  final String id;
  final int season, episode;
  final String? title, url;
  Episode.fromJson(Map<String, dynamic> j)
      : id = j['id'].toString(),
        season = (j['season'] as int?) ?? 1,
        episode = (j['episode'] as int?) ?? 1,
        title = _s(j['title']),
        url = _s(j['url']);
}

class Game {
  final String id, home, away, status;
  final String? homeLogo, awayLogo, tournament, url;
  final int? hs, aw;
  final DateTime kickoff;
  Game.fromJson(Map<String, dynamic> j)
      : id = j['id'].toString(),
        home = (j['home'] ?? '').toString(),
        away = (j['away'] ?? '').toString(),
        status = (j['status'] ?? 'upcoming').toString(),
        homeLogo = _s(j['home_logo']),
        awayLogo = _s(j['away_logo']),
        tournament = _s(j['tournament']),
        url = _s(j['url']),
        hs = j['home_score'] as int?,
        aw = j['away_score'] as int?,
        kickoff = DateTime.parse(j['kickoff'].toString()).toLocal();
}
