import 'package:flutter_test/flutter_test.dart';
import 'package:waveflix/core/config/api_config.dart';
import 'package:waveflix/models/download_item.dart';
import 'package:waveflix/models/media_item.dart';
import 'package:waveflix/models/subscription_plan.dart';
import 'package:waveflix/models/user_profile.dart';
import 'package:waveflix/providers/account_state.dart';
import 'package:waveflix/services/geniuspay_service.dart';
import 'package:waveflix/services/open_stream_catalog.dart';

void main() {
  group('MediaItem', () {
    test('fromJson parses movie and builds movie embedUrl', () {
      final item = MediaItem.fromJson({
        'id': 693134,
        'title': 'Dune : Deuxième Partie',
        'media_type': 'movie',
        'overview': 'Paul Atreides s’unit à Chani et aux Fremen.',
        'poster_path': '/poster.jpg',
        'backdrop_path': '/backdrop.jpg',
        'vote_average': 8.4,
        'release_date': '2024-02-28',
        'runtime': 166,
        'genres': [
          {'name': 'Science-Fiction'},
          'Aventure',
        ],
      });

      expect(item.id, '693134');
      expect(item.title, 'Dune : Deuxième Partie');
      expect(item.type, MediaType.movie);
      expect(item.year, 2024);
      expect(item.rating, 8.4);
      expect(item.duration, '166 min');
      expect(item.genres, ['Science-Fiction', 'Aventure']);
      expect(item.posterUrl, 'https://image.tmdb.org/t/p/w500/poster.jpg');
      expect(item.embedUrl(), ApiConfig.movieEmbedUrl('693134'));
    });

    test('fromJson parses series and builds series embedUrl', () {
      final item = MediaItem.fromJson({
        'tmdb_id': '1399',
        'name': 'Chroniques du Nord',
        'type': 'tv',
        'number_of_seasons': 3,
      });

      expect(item.id, '1399');
      expect(item.type, MediaType.series);
      expect(item.seasonCount, 3);
      expect(item.duration, '3 saisons');
      expect(
        item.embedUrl(season: 2, episode: 5),
        ApiConfig.seriesEmbedUrl('1399', season: 2, episode: 5),
      );
    });
  });

  group('SubscriptionPlans', () {
    test('all contains the 3 FCFA plans', () {
      expect(SubscriptionPlans.all.length, 3);
      expect(
        SubscriptionPlans.all.map((p) => p.id),
        containsAll(['essentiel', 'famille', 'premium']),
      );
      expect(SubscriptionPlans.byId('essentiel').monthlyPrice, 500);
    });

    test('byId resolves known plans, legacy aliases, and falls back to essentiel', () {
      expect(SubscriptionPlans.byId('premium').id, 'premium');
      expect(SubscriptionPlans.byId('essentiel_pub').id, 'essentiel');
      expect(SubscriptionPlans.byId('standard').id, 'essentiel');
      expect(SubscriptionPlans.byId('inconnu').id, 'essentiel');
    });
  });

  group('DownloadItem', () {
    test('toJson / fromJson round-trip preserves values', () {
      const original = DownloadItem(
        mediaId: '42',
        title: 'L’Ombre du Réseau',
        typeLabel: 'Série',
        posterUrl: 'https://example.com/poster.jpg',
        quality: 'Full HD 1080p',
        sizeMb: 820,
        progress: 0.75,
        status: DownloadStatus.downloading,
        season: 2,
        episode: 4,
        episodeTitle: 'Le Signal',
      );

      final restored = DownloadItem.fromJson(original.toJson());

      expect(restored.mediaId, original.mediaId);
      expect(restored.title, original.title);
      expect(restored.typeLabel, original.typeLabel);
      expect(restored.posterUrl, original.posterUrl);
      expect(restored.quality, original.quality);
      expect(restored.sizeMb, original.sizeMb);
      expect(restored.progress, original.progress);
      expect(restored.status, DownloadStatus.downloading);
      expect(restored.season, 2);
      expect(restored.episode, 4);
      expect(restored.episodeTitle, 'Le Signal');
    });

    test('episodeLabel formats with and without episodeTitle', () {
      const movie = DownloadItem(
        mediaId: '1',
        title: 'Film Test',
        typeLabel: 'Film',
        posterUrl: '',
        sizeMb: 1200,
      );
      expect(movie.episodeLabel, '');

      const epNoTitle = DownloadItem(
        mediaId: '2',
        title: 'Série Test',
        typeLabel: 'Série',
        posterUrl: '',
        sizeMb: 450,
        season: 1,
        episode: 3,
      );
      expect(epNoTitle.episodeLabel, 'S01E03');

      const epWithTitle = DownloadItem(
        mediaId: '3',
        title: 'Série Test',
        typeLabel: 'Série',
        posterUrl: '',
        sizeMb: 450,
        season: 2,
        episode: 11,
        episodeTitle: 'Révélation',
      );
      expect(epWithTitle.episodeLabel, 'S02E11 • Révélation');
    });
  });

  group('UserProfile', () {
    test('toJson / fromJson round-trip preserves fields', () {
      const profile = UserProfile(
        id: 'p_1',
        name: 'Camille',
        avatarColorValue: 0xFF8B5CF6,
        avatarIconCode: 0xe491,
        isKids: false,
        maturityRating: '16+',
        pinCode: '1234',
        preferredLanguage: 'Français',
        autoplayNext: false,
        autoplayPreviews: true,
      );

      final restored = UserProfile.fromJson(profile.toJson());

      expect(restored.id, profile.id);
      expect(restored.name, profile.name);
      expect(restored.avatarColorValue, profile.avatarColorValue);
      expect(restored.avatarIconCode, profile.avatarIconCode);
      expect(restored.isKids, profile.isKids);
      expect(restored.maturityRating, profile.maturityRating);
      expect(restored.pinCode, '1234');
      expect(restored.hasPin, isTrue);
      expect(restored.preferredLanguage, 'Français');
      expect(restored.autoplayNext, isFalse);
      expect(restored.autoplayPreviews, isTrue);
    });

    test('copyWith updates fields and clearPin removes pinCode', () {
      const profile = UserProfile(
        id: 'p_2',
        name: 'Yanis',
        avatarColorValue: 0xFFE50914,
        avatarIconCode: 0xe491,
        pinCode: '4321',
      );

      final renamed = profile.copyWith(name: 'Yanis Pro', maturityRating: '12+');
      expect(renamed.name, 'Yanis Pro');
      expect(renamed.maturityRating, '12+');
      expect(renamed.pinCode, '4321');

      final unlocked = renamed.copyWith(clearPin: true);
      expect(unlocked.pinCode, isNull);
      expect(unlocked.hasPin, isFalse);
    });
  });

  group('AccountState.verifyPin', () {
    test('allows any pin when profile has no pin set', () {
      final account = AccountState();
      const profileNoPin = UserProfile(
        id: 'p_open',
        name: 'Libre',
        avatarColorValue: 0xFF10B981,
        avatarIconCode: 0xe491,
      );

      expect(account.verifyPin(profileNoPin, ''), isTrue);
      expect(account.verifyPin(profileNoPin, '9999'), isTrue);
    });

    test('validates matching pin and rejects wrong pin', () {
      final account = AccountState();
      const lockedProfile = UserProfile(
        id: 'p_lock',
        name: 'Protégé',
        avatarColorValue: 0xFFE50914,
        avatarIconCode: 0xe491,
        pinCode: '2580',
      );

      expect(account.verifyPin(lockedProfile, '2580'), isTrue);
      expect(account.verifyPin(lockedProfile, ' 2580 '), isTrue);
      expect(account.verifyPin(lockedProfile, '0000'), isFalse);
      expect(account.verifyPin(lockedProfile, ''), isFalse);
    });
  });

  group('Super Admin & OpenStreamCatalog & GeniusPay', () {
    test('superAdminEmail is strictly lebest2ondon@gmail.com', () {
      expect(AccountState.superAdminEmail, 'lebest2ondon@gmail.com');
      final account = AccountState();
      expect(account.isSuperAdmin, isFalse);
    });

    test('OpenStreamCatalog items all provide direct HTTPS MP4 streams', () {
      expect(OpenStreamCatalog.all, isNotEmpty);
      for (final item in OpenStreamCatalog.all) {
        expect(item.hasDirectStream, isTrue);
        expect(item.directStreamUrl!.startsWith('https://'), isTrue);
        expect(item.directStreamUrl!.endsWith('.mp4'), isTrue);
      }
    });

    test('GeniusPayCheckoutSession.fromJson parses nested data payload', () {
      final session = GeniusPayCheckoutSession.fromJson({
        'data': {
          'reference': 'WF-TEST-500',
          'payment_url': 'https://geniuspay.ci/checkout/abc',
          'status': 'pending',
        },
      });
      expect(session.reference, 'WF-TEST-500');
      expect(session.checkoutUrl, 'https://geniuspay.ci/checkout/abc');
      expect(session.status, 'pending');
    });
  });
}
