import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/media_item.dart';
import '../providers/app_state.dart';
import '../widgets/media_card.dart';
import 'detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  final MediaType initialType;

  const CatalogScreen({super.key, this.initialType = MediaType.movie});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialType.index,
    );
  }

  @override
  void didUpdateWidget(covariant CatalogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialType != widget.initialType) {
      _tabController.animateTo(widget.initialType.index);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalogue WaveWatch'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryRed,
          labelColor: Colors.white,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'Films'),
            Tab(text: 'Séries'),
            Tab(text: 'Animes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _MediaGrid(items: state.movies),
          _MediaGrid(items: state.series),
          _MediaGrid(items: state.anime),
        ],
      ),
    );
  }
}

class _MediaGrid extends StatelessWidget {
  final List<MediaItem> items;

  const _MediaGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Aucun contenu disponible pour le moment.',
          style: TextStyle(color: AppTheme.textMuted),
        ),
      );
    }

    final pad = Responsive.horizontalPadding(context);
    final columns = Responsive.gridCrossAxisCount(context);

    return GridView.builder(
      padding: EdgeInsets.all(pad),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        childAspectRatio: 0.58,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return MediaCard(
          item: item,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DetailScreen(item: item)),
            );
          },
        );
      },
    );
  }
}
