import 'package:flutter/foundation.dart';

@immutable
class CollectionItem {
  final String id;
  final String title;
  final String subtitle;
  final int accentColorValue;
  final List<String> itemIds;
  final String tag;

  const CollectionItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.accentColorValue,
    required this.itemIds,
    required this.tag,
  });
}

class PopularCollections {
  PopularCollections._();

  static const List<CollectionItem> all = [
    CollectionItem(
      id: 'col_marvel',
      title: 'Univers Avengers & Marvel',
      subtitle:
          'Super-héros, batailles multiverselles et humour décalé réunis dans une collection explosive.',
      accentColorValue: 0xFFE50914,
      itemIds: ['1003596', '533535', '969681'],
      tag: 'BLOCKBUSTERS',
    ),
    CollectionItem(
      id: 'col_dune',
      title: 'Saga Dune',
      subtitle:
          'Plongez sur Arrakis au cœur de l\'épopée de science-fiction de Denis Villeneuve.',
      accentColorValue: 0xFFD97706,
      itemIds: ['1084242', '693134'],
      tag: 'SCI-FI',
    ),
    CollectionItem(
      id: 'col_spiderverse',
      title: 'Spider-Verse',
      subtitle:
          'Les plus grandes aventures de l\'homme-araignée entre New York et dimensions parallèles.',
      accentColorValue: 0xFF2563EB,
      itemIds: ['969681', '1003596'],
      tag: 'ACTION',
    ),
    CollectionItem(
      id: 'col_hp',
      title: 'Harry Potter',
      subtitle:
          'Redécouvrez la magie de Poudlard dans une nouvelle adaptation ambitieuse et fidèle.',
      accentColorValue: 0xFF7C3AED,
      itemIds: ['1396'],
      tag: 'FANTASTIQUE',
    ),
    CollectionItem(
      id: 'col_shonen',
      title: 'Shonen Anime Cultes',
      subtitle:
          'Combats épiques, pouvoirs légendaires et héros inoubliables en VF et VOSTFR.',
      accentColorValue: 0xFF10B981,
      itemIds: ['95479', '30984', '60572', '65733'],
      tag: 'ANIME',
    ),
  ];
}
