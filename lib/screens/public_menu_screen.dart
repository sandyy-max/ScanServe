import 'package:flutter/material.dart';

import '../services/api_service.dart';

class PublicMenuScreen extends StatefulWidget {
  final String hotelId;
  final String? restaurantName;

  const PublicMenuScreen({
    super.key,
    required this.hotelId,
    this.restaurantName,
  });

  @override
  State<PublicMenuScreen> createState() => _PublicMenuScreenState();
}

class _PublicMenuScreenState extends State<PublicMenuScreen> {
  final _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _menuItems = [];
  Map<String, dynamic>? _restaurant;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    setState(() => _isLoading = true);
    final response = await _apiService.getPublicMenu(widget.hotelId);
    if (!mounted) return;
    setState(() {
      if (response['success'] == true) {
        _menuItems = response['data'] ?? [];
        _restaurant = response['restaurant'];
      }
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.restaurantName ??
        _restaurant?['restaurantName'] ??
        _restaurant?['contact'] ??
        'Restaurant';

    return Scaffold(
      appBar: AppBar(
        title: Text('$name Menu'),
        backgroundColor: const Color(0xFF4A0E1A),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadMenu,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _menuItems.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 200),
                      Center(
                        child: Text(
                          'No dishes available right now.',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _menuItems.length,
                    itemBuilder: (context, index) {
                      final item = _menuItems[index];
                      final isAvailable = item['available'] == true;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['name'] ?? 'Dish',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Rs. ${item['price'] ?? 0}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF4A0E1A),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                (item['description'] ?? '')
                                        .toString()
                                        .trim()
                                        .isEmpty
                                    ? 'No description provided.'
                                    : item['description'],
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isAvailable
                                        ? Colors.green.withOpacity(0.12)
                                        : Colors.red.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isAvailable ? 'Available' : 'Unavailable',
                                    style: TextStyle(
                                      color: isAvailable
                                          ? Colors.green
                                          : Colors.red,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

