import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/item_report.dart';
import '../providers/report_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/report_grid_card.dart';
import '../widgets/segmented_pill.dart';

/// Community feed (FR-05..07): centred "Lost & Found" title, segmented
/// Lost/Found pill toggle, optional search, and a two-column card grid —
/// matching the Explore screen of the Figma design.
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final _searchCtrl = TextEditingController();
  int _statusIndex = 0; // 0 = Lost, 1 = Found
  bool _searchOpen = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportProvider>();
    final status = _statusIndex == 0 ? ReportStatus.lost : ReportStatus.found;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Image.asset(
            'assets/images/sunway_logo.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
        leadingWidth: 72,
        title: const Text('Lost & Found'),
        actions: [
          IconButton(
            icon: Icon(
              _searchOpen ? Icons.search_off : Icons.search,
              color: AppColors.textGrey,
            ),
            onPressed: () {
              setState(() => _searchOpen = !_searchOpen);
              if (!_searchOpen) {
                _searchCtrl.clear();
                reports.setKeyword('');
              }
            },
          ),
          const AvatarButton(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SegmentedPill(
              labels: const ['Lost', 'Found'],
              selectedIndex: _statusIndex,
              onChanged: (i) => setState(() => _statusIndex = i),
            ),
          ),
          if (_searchOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: reports.setKeyword,
                decoration: const InputDecoration(
                  hintText: 'Search items, locations…',
                  prefixIcon: Icon(Icons.search, color: AppColors.textGrey),
                  isDense: true,
                ),
              ),
            ),
          _FilterBar(reports: reports),
          Expanded(child: _FeedGrid(status: status)),
        ],
      ),
    );
  }
}

/// Horizontal category chips plus the resolved-visibility toggle,
/// styled as light outline pills.
class _FilterBar extends StatelessWidget {
  final ReportProvider reports;

  const _FilterBar({required this.reports});

  ChipThemeData _chipStyle(bool selected) => ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: AppColors.imageSurface,
    checkmarkColor: AppColors.primary,
    labelStyle: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: selected ? AppColors.primary : AppColors.textGrey,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        children: [
          for (final category in kReportCategories)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChipTheme(
                data: _chipStyle(reports.category == category),
                child: ChoiceChip(
                  label: Text(category),
                  selected: reports.category == category,
                  onSelected: (selected) =>
                      reports.setCategory(selected ? category : null),
                ),
              ),
            ),
          ChipTheme(
            data: _chipStyle(reports.showResolved),
            child: FilterChip(
              label: const Text('Show resolved'),
              selected: reports.showResolved,
              onSelected: reports.setShowResolved,
            ),
          ),
        ],
      ),
    );
  }
}

/// One status' two-column report grid (three columns on wide screens).
class _FeedGrid extends StatelessWidget {
  final ReportStatus status;

  const _FeedGrid({required this.status});

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportProvider>();
    final items = reports.byStatus(status);

    if (reports.isLoaded && items.isEmpty) {
      return RefreshIndicator(
        onRefresh: reports.loadAll,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: EmptyState(
                icon: status == ReportStatus.lost
                    ? Icons.help_outline
                    : Icons.volunteer_activism_outlined,
                title: 'No ${status.label.toLowerCase()} items here yet',
                message: reports.keyword.isEmpty && reports.category == null
                    ? 'Reports submitted by the community will appear here.'
                    : 'No reports match your current search or filter.',
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: reports.loadAll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 700 ? 3 : 2;
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              mainAxisExtent: 232,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) => ReportGridCard(
              report: items[i],
              onTap: () => Navigator.pushNamed(
                context,
                '/item-detail',
                arguments: items[i],
              ),
            ),
          );
        },
      ),
    );
  }
}
