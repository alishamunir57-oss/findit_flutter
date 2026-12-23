
import 'package:flutter/material.dart';

import '../models/item_model.dart';
import '../services/item_service.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import 'item_details_screen.dart';


class ExploreItemsScreen extends StatefulWidget {
  const ExploreItemsScreen({super.key});

  @override
  State<ExploreItemsScreen> createState() =>
      _ExploreItemsScreenState();
}

class _ExploreItemsScreenState extends State<ExploreItemsScreen> {
  late Future<List<ItemModel>> _itemsFuture;

  final TextEditingController searchController =
      TextEditingController();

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

  String _normalize(String value) =>
      value.toLowerCase().trim();

  List<ItemModel> _filterItems(List<ItemModel> items) {
    final query = _normalize(searchQuery);

    final filteredItems = items.where((item) {
      final matchesType = selectedType == 'All' ||
          _normalize(item.type) == _normalize(selectedType);

      final matchesCategory = selectedCategory == 'All' ||
          _normalize(item.category) ==
              _normalize(selectedCategory);

      final matchesSearch =
          _normalize(item.title).contains(query) ||
          _normalize(item.category).contains(query) ||
          _normalize(item.location).contains(query) ||
          _normalize(item.description).contains(query);

      return matchesType &&
          matchesCategory &&
          matchesSearch;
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
      MaterialPageRoute(
        builder: (_) => ItemDetailsScreen(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Explore Items'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Search name, category or location...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.blue,
                ),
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
                    selectedColor: AppColors.navy,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.textSoft,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => selectedType = type);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(
                  Icons.category_outlined,
                  color: AppColors.navy,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Category',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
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
                    selectedColor: AppColors.skyMid,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: AppColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => selectedCategory = category);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 10),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Sort by:',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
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

          const Divider(height: 1, color: Colors.white70),

          Expanded(
            child: FutureBuilder<List<ItemModel>>(
              future: _itemsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 45,
                          color: AppColors.coral,
                        ),
                        const SizedBox(height: 10),
                        const Text('Unable to load items.'),
                        const SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            setState(_loadItems);
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  );
                }

                final items = _filterItems(snapshot.data ?? []);

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${items.length} item(s) found',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ),

                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refreshItems,
                        child: items.isEmpty
                            ? ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  SizedBox(height: 90),
                                  Icon(
                                    Icons.inventory_2_outlined,
                                    size: 65,
                                    color: AppColors.textSoft,
                                  ),
                                  SizedBox(height: 15),
                                  Center(
                                    child: Text(
                                      'No items found.',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Center(
                                    child: Text(
                                      'Try another search or filter.',
                                      style: TextStyle(
                                        color: AppColors.textSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                itemCount: items.length,
                                itemBuilder: (context, index) {
                                  return _buildItemCard(items[index]);
                                },
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(ItemModel item) {
    final isLost = item.type.toLowerCase() == 'lost';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openItemDetails(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 190,
              width: double.infinity,
              child: item.imageUrl == null ||
                      item.imageUrl!.isEmpty
                  ? const Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 55,
                        color: AppColors.textSoft,
                      ),
                    )
                  : FutureBuilder<String>(
                      future: ImageUploadService.getImageUrl(
                        item.imageUrl!,
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (snapshot.hasError || !snapshot.hasData) {
                          return const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 50,
                            ),
                          );
                        }

                        return Image.network(
                          snapshot.data!,
                          width: double.infinity,
                          height: 190,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 50,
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
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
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
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: AppColors.textSoft,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          item.location,
                          style: const TextStyle(
                            color: AppColors.textSoft,
                          ),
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
                      style: const TextStyle(
                        color: AppColors.textSoft,
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'View Details →',
                      style: TextStyle(
                        color: AppColors.navy,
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
