import 'package:flutter/material.dart';

class AudioTrack {
  final String id;
  final String title;
  final String artist;
  final String category;
  final String durationLabel;
  final String artworkUrl;
  final String streamUrl;
  final int accentColorValue;
  final String description;

  const AudioTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.category,
    required this.durationLabel,
    required this.artworkUrl,
    required this.streamUrl,
    required this.accentColorValue,
    required this.description,
  });

  Color get accentColor => Color(accentColorValue);

  bool get isLive => category == AudioCatalog.categoryLiveRadio;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioTrack && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class AudioCatalog {
  AudioCatalog._();

  static const String categoryAll = 'Tout';
  static const String categoryMusic = 'Musique';
  static const String categoryPodcast = 'Podcast';
  static const String categorySoundtrack = 'Bande Originale';
  static const String categoryLiveRadio = 'Live Radio';

  static const List<String> categories = [
    categoryAll,
    categoryMusic,
    categoryPodcast,
    categorySoundtrack,
    categoryLiveRadio,
  ];

  static const List<AudioTrack> all = [
    AudioTrack(
      id: 'audio_afrobeat_vibes',
      title: 'Afrobeat Vibes — Lagos Midnight',
      artist: 'Collectif Soleil Noir',
      category: categoryMusic,
      durationLabel: '6:12',
      artworkUrl:
          'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
      accentColorValue: 0xFFF97316,
      description:
          'Percussions chaleureuses, guitares chaloupées et cuivres solaires pour une session afrobeat nocturne pleine d\'énergie.',
    ),
    AudioTrack(
      id: 'audio_ost_cinema',
      title: 'Horizon Perdu — Suite Symphonique',
      artist: 'Orchestre WaveFlix Studio',
      category: categorySoundtrack,
      durationLabel: '7:05',
      artworkUrl:
          'https://images.unsplash.com/photo-1507838153414-b4b713384a76?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
      accentColorValue: 0xFFE50914,
      description:
          'Une bande originale cinématographique ample mêlant cordes dramatiques, synthétiseurs analogiques et crescendo épique.',
    ),
    AudioTrack(
      id: 'audio_podcast_cine',
      title: 'Podcast Ciné & Séries — Épisode 42',
      artist: 'Camille Laurent & Mehdi Karoui',
      category: categoryPodcast,
      durationLabel: '5:44',
      artworkUrl:
          'https://images.unsplash.com/photo-1478737270239-2f02b77fc618?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
      accentColorValue: 0xFF8B5CF6,
      description:
          'Décryptage des sorties de la semaine, théories de fans et secrets de réalisation des séries les plus regardées.',
    ),
    AudioTrack(
      id: 'audio_lofi_night',
      title: 'Lo-Fi Night Session — Pluie sur Tokyo',
      artist: 'Kuro Beats',
      category: categoryMusic,
      durationLabel: '5:02',
      artworkUrl:
          'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
      accentColorValue: 0xFF06B6D4,
      description:
          'Accords feutrés de piano électrique, grain vinyle doux et rythmes apaisants pour travailler ou se détendre tard le soir.',
    ),
    AudioTrack(
      id: 'audio_ambient_space',
      title: 'Ambient Space — Odyssée Stellaire',
      artist: 'Nébuleuse & Co.',
      category: categorySoundtrack,
      durationLabel: '5:53',
      artworkUrl:
          'https://images.unsplash.com/photo-1462331940025-496dfbfc7564?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
      accentColorValue: 0xFF3B82F6,
      description:
          'Nappes atmosphériques planantes et textures spatiales immersives conçues pour l\'évasion sonore en haute fidélité.',
    ),
    AudioTrack(
      id: 'audio_electro_pulse',
      title: 'Electro Pulse — Néon 2099',
      artist: 'SynthWave Paris',
      category: categoryMusic,
      durationLabel: '4:39',
      artworkUrl:
          'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-6.mp3',
      accentColorValue: 0xFFEC4899,
      description:
          'Basses synthétiques vibrantes et pulsations électro futuristes inspirées des grands classiques cyberpunk.',
    ),
    AudioTrack(
      id: 'audio_live_radio',
      title: 'WaveFlix Live Radio — Mix 24/7',
      artist: 'En direct • Studio WaveFlix',
      category: categoryLiveRadio,
      durationLabel: 'EN DIRECT',
      artworkUrl:
          'https://images.unsplash.com/photo-1598488035139-bdbb2231ce04?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-7.mp3',
      accentColorValue: 0xFF22C55E,
      description:
          'Flux radio continu animé par nos programmateurs : nouveautés urbaines, classiques ciné et sélections nocturnes.',
    ),
    AudioTrack(
      id: 'audio_podcast_makingof',
      title: 'Dans les Coulisses du Son Cinéma',
      artist: 'Studio Masterclass',
      category: categoryPodcast,
      durationLabel: '5:25',
      artworkUrl:
          'https://images.unsplash.com/photo-1590602847861-f357a9332bbc?auto=format&fit=crop&w=600&q=80',
      streamUrl:
          'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-8.mp3',
      accentColorValue: 0xFFFBBF24,
      description:
          'Rencontre avec des compositeurs et ingénieurs du son autour du mixage spatial, du bruitage et de l\'émotion musicale.',
    ),
  ];

  static List<AudioTrack> byCategory(String category) {
    if (category == categoryAll) return all;
    return all.where((track) => track.category == category).toList();
  }
}
