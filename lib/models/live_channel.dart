import 'package:flutter/material.dart';

class LiveChannel {
  final String id;
  final String name;
  final String category;
  final String currentShow;
  final int viewersCount;
  final bool isLive;
  final int accentColorValue;
  final String streamUrl;

  const LiveChannel({
    required this.id,
    required this.name,
    required this.category,
    required this.currentShow,
    required this.viewersCount,
    this.isLive = true,
    required this.accentColorValue,
    required this.streamUrl,
  });

  Color get accentColor => Color(accentColorValue);

  String get formattedViewers {
    if (viewersCount >= 1000) {
      final k = viewersCount / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1).replaceAll('.', ',')}k';
    }
    return viewersCount.toString();
  }
}

class LiveChannels {
  LiveChannels._();

  static const List<LiveChannel> all = [
    LiveChannel(
      id: 'ww-cine-hd',
      name: 'WaveWatch Ciné HD',
      category: 'Cinéma',
      currentShow: 'Nuit Sci-Fi : Dune — Deuxième Partie',
      viewersCount: 14820,
      isLive: true,
      accentColorValue: 0xFFE50914,
      streamUrl: 'https://wavewatch.bond/live/cine-hd',
    ),
    LiveChannel(
      id: 'ww-series-247',
      name: 'Séries 24/7',
      category: 'Séries',
      currentShow: 'Marathon Thriller : Épisode 4 — L\'Ombre du Réseau',
      viewersCount: 9640,
      isLive: true,
      accentColorValue: 0xFF8B5CF6,
      streamUrl: 'https://wavewatch.bond/live/series-247',
    ),
    LiveChannel(
      id: 'ww-anime-nonstop',
      name: 'Anime Non-Stop',
      category: 'Anime',
      currentShow: 'Arc Shibuya — VOSTFR HD',
      viewersCount: 18350,
      isLive: true,
      accentColorValue: 0xFFF97316,
      streamUrl: 'https://wavewatch.bond/live/anime-nonstop',
    ),
    LiveChannel(
      id: 'ww-sport-live',
      name: 'Sport Live',
      category: 'Sport',
      currentShow: 'Soirée Champions — Avant-Match en Direct',
      viewersCount: 27400,
      isLive: true,
      accentColorValue: 0xFF22C55E,
      streamUrl: 'https://wavewatch.bond/live/sport-live',
    ),
    LiveChannel(
      id: 'ww-decouverte',
      name: 'Découverte',
      category: 'Documentaire',
      currentShow: 'Les Abysses Inexplorés : Planète Bleue 4K',
      viewersCount: 5180,
      isLive: true,
      accentColorValue: 0xFF06B6D4,
      streamUrl: 'https://wavewatch.bond/live/decouverte',
    ),
    LiveChannel(
      id: 'ww-kids-tv',
      name: 'Kids TV',
      category: 'Jeunesse',
      currentShow: 'Les Aventuriers de l\'Étoile — Saison 2',
      viewersCount: 7290,
      isLive: true,
      accentColorValue: 0xFFFBBF24,
      streamUrl: 'https://wavewatch.bond/live/kids-tv',
    ),
  ];
}
