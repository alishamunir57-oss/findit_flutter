import 'package:flutter/material.dart';

import '../models/item_model.dart';
import '../services/item_service.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';
import 'item_details_screen.dart';

class ExploreItemsScreen extends StatefulWidget {
  final bool embedded;

  const ExploreItemsScreen({super.key, this.embedded = false});

  @override
  State<ExploreItemsScreen> createState() => _ExploreItemsScreenState();
}

class _ExploreItemsScreenState extends State<ExploreItemsScreen> {
  late Future<List<ItemModel>> _itemsFuture;

  final TextEditingController searchController = TextEditingController();

  String selectedType = 'All';
  String selectedCategory = 'All';
  String selectedSort = 'Newest First';
  String searchQuery = '';

  final List<String> categories = [
    'All',
    'Electronics',
    'Bags',
    'Documents',
    'Accessories',
    'Clothing',
    'Keys',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() {
    _itemsFuture = ItemService.getAllItems();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshItems() async {
    setState(_loadItems);
    await _itemsFuture;
  }

  String _normalize(String value) => value.toLowerCase().trim();

  List<ItemModel> _filterItems(List<ItemModel> items) {
    final query = _normalize(searchQuery);

    final filteredItems = items.where((item) {
      final matchesType =
          selectedType == 'All' ||
          _normalize(item.type) == _normalize(selectedType);

      final matchesCategory =
          selectedCategory == 'All' ||
          _normalize(item.category) == _normalize(selectedCategory);

      final matchesSearch =
          _normalize(item.title).contains(query) ||
          _normalize(item.category).contains(query) ||
          _normalize(item.location).contains(query) ||
          _normalize(item.description).contains(query);

      return matchesType && matchesCategory && matchesSearch;
    }).toList();

    filteredItems.sort((a, b) {
      return selectedSort == 'Newest First'
          ? b.itemDate.compareTo(a.itemDate)
          : a.itemDate.compareTo(b.itemDate);
    });

    return filteredItems;
  }

  void _clearFilters() {
    setState(() {
      searchController.clear();
      searchQuery = '';
      selectedType = 'All';
      selectedCategory = 'All';
      selectedSort = 'Newest First';
    });
  }

  void _openItemDetails(ItemModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailsScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.embedded
          ? null
          : AppBar(title: const Text('Explore Items')),
      body: FutureBuilder<List<ItemModel>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 45,
                      color: AppColors.coral,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Unable to load items.',
                      style: TextStyle(color: context.findItText),
                    ),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => setState(_loadItems),
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = _filterItems(snapshot.data ?? []);
          return RefreshIndicator(
            onRefresh: _refreshItems,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildFeedFilters()),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: Text(
                      '${items.length} item(s) found',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.findItText,
                      ),
                    ),
                  ),
                ),
                if (items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 65,
                          color: context.findItTextSoft,
                        ),
                        SizedBox(height: 15),
                        Text(
                          'No items found.',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: context.findItText,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Try another search or filter.',
                          style: TextStyle(color: context.findItTextSoft),
                        ),
                      ],
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildItemCard(items[index]),
                        childCount: items.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeedFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: searchController,
            onChanged: (value) => setState(() => searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search name, category or location...',
              prefixIcon: Icon(Icons.search, color: context.findItAccent),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        searchController.clear();
                        setState(() => searchQuery = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: ['All', 'Lost', 'Found'].map((type) {
              final selected = selectedType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ChoiceChip(
                  label: Text(type),
                  selected: selected,
                  selectedColor: context.isFindItDark
                      ? context.findItAccent
                      : AppColors.navy,
                  backgroundColor: context.findItSurface,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : context.findItTextSoft,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => selectedType = type),
                ),
              );
            }).toList(),
          ),
        ),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            title: Text(
              'More filters and sorting',
              style: TextStyle(
                color: context.findItText,
                fontWeight: FontWeight.w700,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.category_outlined,
                      color: context.findItText,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Category',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.findItText,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear Filters'),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 43,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: categories.map((category) {
                    final selected = selectedCategory == category;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: selected,
                        selectedColor: context.isFindItDark
                            ? context.findItAccent
                            : AppColors.skyMid,
                        backgroundColor: context.findItSurface,
                        labelStyle: TextStyle(
                          color: context.findItText,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => selectedCategory = category),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      'Sort by:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.findItText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButton<String>(
                        value: selectedSort,
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(
                            value: 'Newest First',
                            child: Text('Newest First'),
                          ),
                          DropdownMenuItem(
                            value: 'Oldest First',
                            child: Text('Oldest First'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => selectedSort = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: context.findItBorder),
      ],
    );
  }

  Widget _buildItemCard(ItemModel item) {
    final isLost = item.type.toLowerCase() == 'lost';
    final imageHeight = (MediaQuery.sizeOf(context).width * 1.12)
        .clamp(300.0, 500.0)
        .toDouble();

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openItemDetails(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  ProfileAvatar(imagePath: item.ownerProfile?.avatarPath),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.ownerProfile?.fullName ?? 'FindIT user',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.findItText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Posted this item',
                          style: TextStyle(
                            color: context.findItTextSoft,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: imageHeight,
              width: double.infinity,
              child: item.imageUrl == null || item.imageUrl!.isEmpty
                  ? Container(
                      color: context.findItSurfaceSoft,
                      child: Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 65,
                          color: context.findItTextSoft,
                        ),
                      ),
                    )
                  : FutureBuilder<String>(
                      future: ImageUploadService.getImageUrl(item.imageUrl!),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (snapshot.hasError || !snapshot.hasData) {
                          return const Center(
                            child: Icon(Icons.broken_image_outlined, size: 50),
                          );
                        }

                        return Image.network(
                          snapshot.data!,
                          width: double.infinity,
                          height: imageHeight,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stackTrace) {
                            return Container(
                              color: context.findItSurfaceSoft,
                              child: Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 60,
                                  color: context.findItTextSoft,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: context.findItText,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isLost
                              ? const Color(0xFFFFE4D6)
                              : const Color(0xFFD8F7E8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isLost ? 'LOST' : 'FOUND',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isLost
                                ? AppColors.coral
                                : const Color(0xFF16875D),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Text(
                    item.category,
                    style: TextStyle(
                      color: context.findItAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: context.findItTextSoft,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          item.location,
                          style: TextStyle(color: context.findItTextSoft),
                        ),
                      ),
                    ],
                  ),

                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      item.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.findItTextSoft),
                    ),
                  ],

                  const SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'View Details →',
                      style: TextStyle(
                        color: context.findItText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
