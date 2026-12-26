import 'package:flutter/foundation.dart';

@immutable
class ActorItem {
  final String id;
  final String name;
  final String role;
  final String bio;
  final double popularity;
  final int avatarColorValue;
  final List<String> knownForTitles;

  const ActorItem({
    required this.id,
    required this.name,
    required this.role,
    required this.bio,
    required this.popularity,
    required this.avatarColorValue,
    required this.knownForTitles,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class TrendingActors {
  TrendingActors._();

  static const List<ActorItem> all = [
    ActorItem(
      id: 'actor_rdj',
      name: 'Robert Downey Jr.',
      role: 'Acteur & Producteur',
      bio:
          'Figure emblématique du cinéma mondial et oscarisé pour Oppenheimer, Robert Downey Jr. revient au cœur du multivers dans le rôle très attendu du Docteur Doom.',
      popularity: 98.4,
      avatarColorValue: 0xFFE50914,
      knownForTitles: [
        'Avengers : Doomsday',
        'Oppenheimer',
        'Iron Man',
      ],
    ),
    ActorItem(
      id: 'actor_chalamet',
      name: 'Timothée Chalamet',
      role: 'Acteur',
      bio:
          'Révélation majeure de sa génération, il incarne Paul Atréides dans la saga Dune et s\'impose autant dans le cinéma d\'auteur que dans les grandes fresques de science-fiction.',
      popularity: 96.7,
      avatarColorValue: 0xFFD97706,
      knownForTitles: [
        'Dune : Troisième partie',
        'Dune : Deuxième partie',
        'Wonka',
      ],
    ),
    ActorItem(
      id: 'actor_zendaya',
      name: 'Zendaya',
      role: 'Actrice & Chanteuse',
      bio:
          'Actrice primée aux Emmy Awards, Zendaya brille dans les franchises Dune et Spider-Man tout en multipliant les projets dramatiques salués par la critique.',
      popularity: 95.9,
      avatarColorValue: 0xFF8B5CF6,
      knownForTitles: [
        'Dune : Deuxième partie',
        'Dune : Troisième partie',
        'Spider-Man : Brand New Day',
      ],
    ),
    ActorItem(
      id: 'actor_holland',
      name: 'Tom Holland',
      role: 'Acteur',
      bio:
          'Inoubliable interprète de Peter Parker, Tom Holland conjugue cascades spectaculaires et jeu sensible au cœur de l\'univers cinématographique Marvel.',
      popularity: 93.2,
      avatarColorValue: 0xFF2563EB,
      knownForTitles: [
        'Spider-Man : Brand New Day',
        'Avengers : Doomsday',
        'Uncharted',
      ],
    ),
    ActorItem(
      id: 'actor_mchall',
      name: 'Michael C. Hall',
      role: 'Acteur & Musicien',
      bio:
          'Célèbre pour son rôle culte de Dexter Morgan, Michael C. Hall retrouve son personnage emblématique dans une nouvelle intrigue sombre et haletante.',
      popularity: 89.5,
      avatarColorValue: 0xFFDC2626,
      knownForTitles: [
        'Dexter: Resurrection',
        'Six Feet Under',
      ],
    ),
    ActorItem(
      id: 'actor_collins',
      name: 'Lily Collins',
      role: 'Actrice & Productrice',
      bio:
          'Héroïne pétillante d\'Emily in Paris, Lily Collins séduit un public international grâce à son charme naturel et son sens de la comédie romantique.',
      popularity: 87.8,
      avatarColorValue: 0xFFEC4899,
      knownForTitles: [
        'Emily in Paris',
        'Love, Rosie',
      ],
    ),
    ActorItem(
      id: 'actor_reynolds',
      name: 'Ryan Reynolds',
      role: 'Acteur & Producteur',
      bio:
          'Maître de l\'humour décalé et de l\'auto-dérision, Ryan Reynolds a propulsé Deadpool parmi les plus grands succès du cinéma d\'action moderne.',
      popularity: 94.1,
      avatarColorValue: 0xFFEF4444,
      knownForTitles: [
        'Deadpool & Wolverine',
        'Free Guy',
      ],
    ),
    ActorItem(
      id: 'actor_jackman',
      name: 'Hugh Jackman',
      role: 'Acteur & Chanteur',
      bio:
          'Artiste complet à la carrière impressionnante, Hugh Jackman signe un retour mémorable en Wolverine aux côtés de Deadpool dans une aventure explosive.',
      popularity: 92.6,
      avatarColorValue: 0xFFCA8A04,
      knownForTitles: [
        'Deadpool & Wolverine',
        'Logan',
        'The Greatest Showman',
      ],
    ),
  ];
}
