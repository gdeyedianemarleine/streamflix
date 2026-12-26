import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/calendar_event.dart';
import '../models/media_item.dart';
import '../providers/account_state.dart';
import '../providers/app_state.dart';
import 'detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  String _selectedFilter = 'Tout';

  static const List<String> _filters = [
    'Tout',
    'Premières',
    'Film',
    'Série',
    'Anime',
  ];

  List<CalendarEvent> get _filteredEvents {
    return ReleaseCalendar.events.where((event) {
      if (_selectedFilter == 'Tout') return true;
      if (_selectedFilter == 'Premières') return event.isPremiere;
      return event.type == _selectedFilter;
    }).toList();
  }

  MediaItem? _findMedia(AppState appState, String mediaId) {
    for (final item in appState.allMedia) {
      if (item.id == mediaId) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();
    final appState = context.watch<AppState>();
    final pad = Responsive.horizontalPadding(context);

    final grouped = <String, List<CalendarEvent>>{};
    for (final day in ReleaseCalendar.dayOrder) {
      final dayEvents =
          _filteredEvents.where((e) => e.dayLabel == day).toList();
      if (dayEvents.isNotEmpty) {
        grouped[day] = dayEvents;
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Calendrier des sorties'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final selected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedFilter = filter),
                        selectedColor: AppTheme.primaryRed,
                        backgroundColor: AppTheme.surfaceElevated,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide.none,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          if (grouped.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'Aucune sortie prévue pour ce filtre.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 28),
              sliver: SliverList.builder(
                itemCount: grouped.length,
                itemBuilder: (context, index) {
                  final day = grouped.keys.elementAt(index);
                  final events = grouped[day]!;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 18,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryRed,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              day,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(${events.length})',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...events.map((event) {
                          final reminderSet =
                              account.isReminderSet(event.mediaId);
                          final media = _findMedia(appState, event.mediaId);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: event.isPremiere
                                    ? AppTheme.primaryRed
                                        .withValues(alpha: 0.45)
                                    : AppTheme.divider,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: media == null
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              DetailScreen(item: media),
                                        ),
                                      );
                                    },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceElevated,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        event.timeLabel,
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                event.title,
                                                style: const TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              if (event.isPremiere)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.primaryRed,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: const Text(
                                                    'PREMIÈRE',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      letterSpacing: 0.4,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            event.subtitle,
                                            style: const TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            event.type.toUpperCase(),
                                            style: const TextStyle(
                                              color: AppTheme.textMuted,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      tooltip: reminderSet
                                          ? 'Rappel activé'
                                          : 'Me rappeler',
                                      onPressed: () {
                                        account.toggleReminder(event.mediaId);
                                        final nowSet = account
                                            .isReminderSet(event.mediaId);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              nowSet
                                                  ? 'Rappel activé pour « ${event.title} ».'
                                                  : 'Rappel retiré pour « ${event.title} ».',
                                            ),
                                          ),
                                        );
                                      },
                                      icon: Icon(
                                        reminderSet
                                            ? Icons.notifications_active_rounded
                                            : Icons.notifications_none_rounded,
                                        color: reminderSet
                                            ? AppTheme.gold
                                            : AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
