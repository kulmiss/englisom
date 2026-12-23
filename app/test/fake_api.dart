import 'package:dio/dio.dart';
import 'package:englisom/data/remote/api_client.dart';

/// A pretend backend with the same answers as the Laravel API.
class FakeApi extends ApiClient {
  FakeApi() : super('http://test');

  bool online = true;
  String packVersion = 'v1';
  final calls = <String>[];
  final bodies = <String, Map<String, dynamic>?>{};
  int points = 0;

  /// Attempts for this lesson get a 422, like the server's anti-cheat.
  int? refuseLessonId;

  /// When set, every call fails with this HTTP status (e.g. 401, 429).
  int? failStatus;

  /// False: the answer comes from something else than our API (a wrong
  /// address, a firewall page).
  bool ours = true;

  /// Runs in the middle of a GET /me, like something the learner does while
  /// the phone waits for a slow network.
  Future<void> Function()? duringMe;

  /// Extra settings in GET /config.
  Map<String, dynamic> config = {};

  /// The answer of a shop call is lost on the way (the server did it).
  bool loseNextShopAnswer = false;
  final shopCalls = <Map<String, dynamic>?>[];

  DioException _refusal(String path, int status, [Object? data]) {
    final req = RequestOptions(path: path);
    return DioException(
      requestOptions: req,
      response: Response(
        requestOptions: req,
        statusCode: status,
        data: data,
        headers: Headers.fromMap({
          if (ours) apiMark: ['1'],
        }),
      ),
    );
  }

  void _check(String what) {
    calls.add(what);
    if (!online) throw Exception('offline');
    if (failStatus != null) {
      throw _refusal(what, failStatus!);
    }
  }

  @override
  Future<Map<String, dynamic>> get(String path) async {
    _check('GET $path');
    if (path == '/me') await duringMe?.call();
    return switch (path) {
      '/course' => {
        'levels': [
          {
            'id': 1,
            'code': 'A1',
            'title': 'Beginner',
            'title_so': 'Bilow',
            'units': [
              {
                'id': 7,
                'title': 'Greetings',
                'title_so': 'Salaanta',
                'pack_version': packVersion,
                'lessons': [
                  {'id': 70, 'title_so': 'Salaan', 'word_count': 1},
                ],
              },
            ],
          },
        ],
      },
      '/units/7/pack' => {
        'id': 7,
        'title_so': 'Salaanta',
        'grammar_tip_so': 'Talo',
        'pack_version': packVersion,
        'lessons': [
          {
            'id': 70,
            'title_so': 'Salaan',
            'question_count': 3,
            'items': [
              {
                'id': 1,
                'type': 'word',
                'english': 'Hello',
                'somali': 'Haye',
                'pronunciation_so': 'He-loo',
                'example_en': 'Hello, Amina!',
                'example_so': 'Haye, Amina!',
              },
            ],
          },
        ],
      },
      '/me' => {
        'user': {'name': 'Server', 'points': points, 'streak_days': 3},
      },
      '/progress' => {
        'lessons': [
          {'lesson_id': 70, 'status': 'completed', 'best_score': 80},
        ],
        'words': [
          {
            'item_id': 1,
            'box': 2,
            'due_at': '2030-01-01T00:00:00Z',
            'is_favorite': true,
          },
        ],
      },
      '/stats/weekly' => {
        'days': [
          for (var i = 0; i < 7; i++) {'points': i * 10},
        ],
      },
      '/config' => {
        'hearts_max': 4,
        'shop': [
          {'key': 'streak_freeze', 'price_points': 150},
          {'key': 'hearts_refill', 'price_points': 300},
        ],
        ...config,
      },
      _ => throw Exception('unknown $path'),
    };
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    _check('POST $path');
    final attempts = (body?['attempts'] as List?) ?? const [];
    if (refuseLessonId != null &&
        attempts.any((a) => (a as Map)['lesson_id'] == refuseLessonId)) {
      throw _refusal(path, 422, {'message': 'answers'});
    }
    if (path.startsWith('/shop/')) {
      shopCalls.add(body);
      await Future<void>.delayed(Duration.zero);
      if (loseNextShopAnswer) {
        loseNextShopAnswer = false;
        throw Exception('connection lost');
      }
    }
    bodies[path] = body;
    points += 50;
    return {
      'results': [],
      'user': {'points': points},
    };
  }

  @override
  Future<Map<String, dynamic>> send(
    String method,
    String path,
    Map<String, dynamic>? body,
  ) async {
    _check('$method $path');
    bodies[path] = body;
    return {};
  }
}
