import 'package:flutter/foundation.dart';

@immutable
class CalendarEvent {
  final String id;
  final String title;
  final String subtitle;
  final String dayLabel;
  final String timeLabel;
  final String type;
  final String mediaId;
  final bool isPremiere;

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.dayLabel,
    required this.timeLabel,
    required this.type,
    required this.mediaId,
    this.isPremiere = false,
  });
}

class ReleaseCalendar {
  ReleaseCalendar._();

  static const List<String> dayOrder = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  static const List<CalendarEvent> events = [
    CalendarEvent(
      id: 'cal_1',
      title: 'Jujutsu Kaisen',
      subtitle: 'Saison 2 • Épisode inédit en simulcast VOSTFR',
      dayLabel: 'Lundi',
      timeLabel: '18h00',
      type: 'Anime',
      mediaId: '95479',
      isPremiere: true,
    ),
    CalendarEvent(
      id: 'cal_2',
      title: 'Dexter: Resurrection',
      subtitle: 'Saison 1 • Épisode 4 — « Sans laisser de trace »',
      dayLabel: 'Mardi',
      timeLabel: '21h00',
      type: 'Série',
      mediaId: '259909',
    ),
    CalendarEvent(
      id: 'cal_3',
      title: 'Bleach',
      subtitle: 'Nouvel épisode de la Guerre Sanglante (HD 1080p)',
      dayLabel: 'Mercredi',
      timeLabel: '16h30',
      type: 'Anime',
      mediaId: '30984',
    ),
    CalendarEvent(
      id: 'cal_4',
      title: 'Avengers : Doomsday',
      subtitle: 'Sortie événement en 4K HDR & Dolby Atmos',
      dayLabel: 'Mercredi',
      timeLabel: '20h30',
      type: 'Film',
      mediaId: '1003596',
      isPremiere: true,
    ),
    CalendarEvent(
      id: 'cal_5',
      title: 'Emily in Paris',
      subtitle: 'Nouveaux épisodes bonus de la saison 4 en MULTI',
      dayLabel: 'Jeudi',
      timeLabel: '09h00',
      type: 'Série',
      mediaId: '82596',
    ),
    CalendarEvent(
      id: 'cal_6',
      title: 'Dune : Troisième partie',
      subtitle: 'Avant-première exclusive WaveFlix Ultra HD',
      dayLabel: 'Vendredi',
      timeLabel: '21h00',
      type: 'Film',
      mediaId: '1084242',
      isPremiere: true,
    ),
    CalendarEvent(
      id: 'cal_7',
      title: 'Harry Potter (La Série)',
      subtitle: 'Saison 1 • Épisode 3 — « Le Choixpeau magique »',
      dayLabel: 'Vendredi',
      timeLabel: '22h00',
      type: 'Série',
      mediaId: '1396',
    ),
    CalendarEvent(
      id: 'cal_8',
      title: 'Spider-Man : Brand New Day',
      subtitle: 'Édition spéciale directeur + bonus coulisses',
      dayLabel: 'Samedi',
      timeLabel: '20h00',
      type: 'Film',
      mediaId: '969681',
    ),
    CalendarEvent(
      id: 'cal_9',
      title: 'Pokémon',
      subtitle: 'Marathon week-end : 3 nouveaux épisodes VF',
      dayLabel: 'Samedi',
      timeLabel: '10h00',
      type: 'Anime',
      mediaId: '60572',
    ),
    CalendarEvent(
      id: 'cal_10',
      title: 'Stranger Things',
      subtitle: 'Soirée rétrospective 4K UHD & making-of inédit',
      dayLabel: 'Dimanche',
      timeLabel: '20h45',
      type: 'Série',
      mediaId: '66732',
      isPremiere: true,
    ),
  ];
}
