import '../models/episode.dart';
import '../models/media_item.dart';

/// Catalogue réel de films et courts-métrages open-source / Creative Commons
/// (Blender Foundation & Google Cloud public media CDN).
///
/// Tous les flux sont des URL HTTPS MP4 directes :
/// - 0 publicité
/// - 0 redirection externe
/// - Lecture native fluide via `video_player`
/// - Téléchargement réel hors-ligne via `path_provider`
class OpenStreamCatalog {
  OpenStreamCatalog._();

  static const List<MediaItem> movies = [
    MediaItem(
      id: 'os-tears-of-steel',
      title: 'Tears of Steel',
      originalTitle: 'Tears of Steel',
      type: MediaType.movie,
      synopsis:
          'Dans un Amsterdam futuriste ravagé par des machines rebelles, un groupe de résistants tente de rejouer un souvenir clé pour sauver l\'humanité.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/TearsOfSteel.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/TearsOfSteel.jpg',
      rating: 8.6,
      year: 2024,
      duration: '12 min',
      quality: 'HD 1080p',
      language: 'VOSTFR',
      genres: ['Science-Fiction', 'Action', 'Aventure'],
      isFeatured: true,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
    ),
    MediaItem(
      id: 'os-sintel',
      title: 'Sintel',
      originalTitle: 'Sintel',
      type: MediaType.movie,
      synopsis:
          'Une jeune guerrière solitaire parcourt des terres dangereuses à la recherche d\'un petit dragon qu\'elle a recueilli et perdu.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/Sintel.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/Sintel.jpg',
      rating: 8.8,
      year: 2023,
      duration: '15 min',
      quality: 'HD 1080p',
      language: 'VOSTFR',
      genres: ['Fantastique', 'Aventure', 'Drame'],
      isFeatured: true,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
    ),
    MediaItem(
      id: 'os-elephants-dream',
      title: 'Elephants Dream',
      originalTitle: 'Elephants Dream',
      type: MediaType.movie,
      synopsis:
          'Deux voyageurs explorent une machine gigantesque et énigmatique où chaque choix façonne la réalité qui les entoure.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ElephantsDream.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ElephantsDream.jpg',
      rating: 7.9,
      year: 2022,
      duration: '11 min',
      quality: 'HD 1080p',
      language: 'VOSTFR',
      genres: ['Science-Fiction', 'Animation', 'Drame'],
      isFeatured: true,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    ),
    MediaItem(
      id: 'os-subaru-escape',
      title: 'Horizons Sauvages',
      originalTitle: 'See The World',
      type: MediaType.movie,
      synopsis:
          'Un road-trip immersif à travers les routes de montagne et les forêts brumeuses à la découverte de paysages indomptés.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/SubaruOutbackOnStreetAndDirt.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/SubaruOutbackOnStreetAndDirt.jpg',
      rating: 7.7,
      year: 2024,
      duration: '2 min',
      quality: 'HD 1080p',
      language: 'VF / MULTI',
      genres: ['Aventure', 'Documentaire'],
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/SubaruOutbackSeeTheWorld.mp4',
    ),
  ];

  static const List<MediaItem> series = [
    MediaItem(
      id: 'os-chroniques-feu',
      title: 'Chroniques d\'Action',
      originalTitle: 'Bigger Chronicles',
      type: MediaType.series,
      synopsis:
          'Une anthologie rythmée mêlant cascades, évasions et aventures urbaines filmées en haute définition.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerBlazes.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerBlazes.jpg',
      rating: 8.1,
      year: 2025,
      duration: '1 saison',
      quality: 'HD 1080p',
      language: 'MULTI',
      genres: ['Action', 'Thriller', 'Aventure'],
      seasonCount: 1,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
      episodes: [
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Épisode 1 : Flammes',
          duration: '1 min',
          synopsis: 'Ouverture explosive de la saison en haute définition.',
        ),
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 2,
          title: 'Épisode 2 : Évasion',
          duration: '1 min',
          synopsis: 'Une course contre la montre à travers la ville.',
        ),
      ],
    ),
    MediaItem(
      id: 'os-grandes-evasions',
      title: 'Grandes Évasions',
      originalTitle: 'For Bigger Escapes',
      type: MediaType.series,
      synopsis:
          'Évadez-vous loin du quotidien à travers une série de courts récits visuels pensés pour le grand écran.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerEscapes.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerEscapes.jpg',
      rating: 7.8,
      year: 2025,
      duration: '1 saison',
      quality: 'HD 1080p',
      language: 'VF',
      genres: ['Aventure', 'Drame'],
      seasonCount: 1,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
      episodes: [
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Cap sur l\'inconnu',
          duration: '1 min',
          synopsis: 'Premier épisode de l\'anthologie Grandes Évasions.',
        ),
      ],
    ),
    MediaItem(
      id: 'os-vitesse-libre',
      title: 'Vitesse Libre',
      originalTitle: 'Joyrides',
      type: MediaType.series,
      synopsis:
          'Entre adrénaline et liberté, découvrez des séquences spectaculaires prêtes à être lues instantanément.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerJoyrides.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerJoyrides.jpg',
      rating: 7.6,
      year: 2024,
      duration: '1 saison',
      quality: 'HD 1080p',
      language: 'MULTI',
      genres: ['Action', 'Aventure'],
      seasonCount: 1,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4',
      episodes: [
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Départ lancé',
          duration: '1 min',
          synopsis: 'Premier tronçon sur les routes panoramiques.',
        ),
      ],
    ),
  ];

  static const List<MediaItem> anime = [
    MediaItem(
      id: 'os-big-buck-bunny',
      title: 'Big Buck Bunny',
      originalTitle: 'Big Buck Bunny',
      type: MediaType.anime,
      synopsis:
          'Un lapin géant et pacifique voit sa tranquillité troublée par trois rongeurs espiègles et décide de leur donner une leçon mémorable.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/BigBuckBunny.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/BigBuckBunny.jpg',
      rating: 8.7,
      year: 2024,
      duration: '10 min',
      quality: 'HD 1080p',
      language: 'VF / MULTI',
      genres: ['Anime', 'Comédie', 'Aventure'],
      seasonCount: 1,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      episodes: [
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Le réveil de la forêt',
          duration: '10 min',
          synopsis: 'L\'intégrale en haute définition sans publicité.',
        ),
      ],
    ),
    MediaItem(
      id: 'os-sintel-anim',
      title: 'Sintel : L\'Odyssée',
      originalTitle: 'Sintel',
      type: MediaType.anime,
      synopsis:
          'Version complète d\'animation 3D épique retraçant le voyage initiatique de Sintel à la recherche de son compagnon.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/Sintel.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/Sintel.jpg',
      rating: 8.9,
      year: 2024,
      duration: '15 min',
      quality: 'HD 1080p',
      language: 'VOSTFR',
      genres: ['Anime', 'Fantastique', 'Aventure'],
      seasonCount: 1,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
    ),
    MediaItem(
      id: 'os-instants-fun',
      title: 'Instants Pop',
      originalTitle: 'For Bigger Fun',
      type: MediaType.anime,
      synopsis:
          'Capsule colorée et dynamique conçue pour tester le chargement instantané du lecteur natif WaveFlix.',
      posterUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerFun.jpg',
      backdropUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerFun.jpg',
      rating: 7.5,
      year: 2025,
      duration: '1 min',
      quality: 'HD 1080p',
      language: 'MULTI',
      genres: ['Anime', 'Comédie'],
      seasonCount: 1,
      directStreamUrl:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
    ),
  ];

  static List<MediaItem> get all => [...movies, ...series, ...anime];
}
