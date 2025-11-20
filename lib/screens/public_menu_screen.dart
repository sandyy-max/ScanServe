import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final Map<String, int> _cart = {};
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  bool _isPlacingOrder = false;
  List<dynamic> _menuItems = [];
  Map<String, dynamic>? _restaurant;

  bool get _hasWifi =>
      (_restaurant?['wifiNetworkName'] ?? '').toString().trim().isNotEmpty;

  int get _cartItemCount =>
      _cart.values.fold<int>(0, (sum, qty) => sum + qty);

  double get _cartTotal {
    return _cart.entries.fold<double>(0, (sum, entry) {
      final item = _findItem(entry.key);
      final price = (item?['price'] ?? 0).toDouble();
      return sum + price * entry.value;
    });
  }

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
      _hasLoadedOnce = true;
    });
    _trimUnavailableCart();
  }

  void _trimUnavailableCart() {
    final keysToRemove = <String>[];
    _cart.forEach((key, _) {
      final item = _findItem(key);
      if (item == null || item['available'] != true) {
        keysToRemove.add(key);
      }
    });
    if (keysToRemove.isEmpty) return;
    setState(() {
      for (final key in keysToRemove) {
        _cart.remove(key);
      }
    });
  }

  Map<String, dynamic>? _findItem(String key) {
    try {
      return _menuItems.firstWhere((item) => _itemKey(item) == key);
    } catch (_) {
      return null;
    }
  }

  String _itemKey(Map<String, dynamic> item) =>
      item['_id']?.toString() ?? item['name'];

  void _incrementItem(Map<String, dynamic> item) {
    if (item['available'] != true) return;
    final key = _itemKey(item);
    setState(() {
      _cart[key] = (_cart[key] ?? 0) + 1;
    });
  }

  void _decrementItem(Map<String, dynamic> item) {
    final key = _itemKey(item);
    if (!_cart.containsKey(key)) return;
    setState(() {
      final nextQty = (_cart[key]! - 1).clamp(0, 999);
      if (nextQty == 0) {
        _cart.remove(key);
      } else {
        _cart[key] = nextQty;
      }
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _placeOrder() async {
    if (_restaurant?['_id'] == null) {
      _showSnack('Restaurant info unavailable. Please refresh and try again.');
      return;
    }

    final items = _cart.entries.map((entry) {
      final item = _findItem(entry.key);
      if (item == null) return null;
      return {
        'name': item['name'],
        'price': item['price'] ?? 0,
        'quantity': entry.value,
      };
    }).whereType<Map<String, dynamic>>().toList();

    if (items.isEmpty) {
      _showSnack('Add at least one dish before placing an order.');
      return;
    }

    setState(() => _isPlacingOrder = true);
    final response = await _apiService.createOrder(
      hotelId: _restaurant!['_id'],
      items: items,
    );
    if (!mounted) return;
    setState(() => _isPlacingOrder = false);
    _showSnack(response['message'] ?? 'Order response received');
    if (response['success'] == true) {
      setState(_cart.clear);
    }
  }

  void _showCartSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final cartEntries = _cart.entries.toList();
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Text(
                    'Your order (${_cartItemCount} items)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  if (cartEntries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        'Add dishes to your cart to place an order.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        primary: false,
                        itemBuilder: (_, index) {
                          final entry = cartEntries[index];
                          final item = _findItem(entry.key);
                          if (item == null) return const SizedBox.shrink();
                          final qty = entry.value;
                          final price = (item['price'] ?? 0).toDouble();
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item['name'] ?? 'Dish',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Rs. ${price.toStringAsFixed(2)}',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _StepperButton(
                                  icon: Icons.remove,
                                  onTap: qty > 0
                                      ? () {
                                          _decrementItem(item);
                                          setSheetState(() {});
                                        }
                                      : null,
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    qty.toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                _StepperButton(
                                  icon: Icons.add,
                                  onTap: () {
                                    _incrementItem(item);
                                    setSheetState(() {});
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                        separatorBuilder: (_, __) =>
                            Divider(color: Colors.grey.shade200),
                        itemCount: cartEntries.length,
                      ),
                    ),
                  if (cartEntries.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Rs. ${_cartTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A0E1A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isPlacingOrder
                            ? null
                            : () async {
                                Navigator.pop(sheetContext);
                                await _placeOrder();
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A0E1A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: _isPlacingOrder
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Place Order',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(_cart.clear);
                        setSheetState(() {});
                      },
                      child: const Text('Clear cart'),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.restaurantName ??
        _restaurant?['restaurantName'] ??
        _restaurant?['contact'] ??
        'Restaurant';
    final wifiName = (_restaurant?['wifiNetworkName'] ?? '').toString().trim();
    final wifiPasswordRaw =
        (_restaurant?['wifiPassword'] ?? '').toString().trim();
    final wifiPassword = wifiPasswordRaw.isEmpty ? null : wifiPasswordRaw;

    final showSkeleton = !_hasLoadedOnce && _isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text('$name Menu'),
        backgroundColor: const Color(0xFF4A0E1A),
        foregroundColor: Colors.white,
      ),
      bottomNavigationBar: _cart.isEmpty
          ? null
          : _CartSummaryBar(
              total: _cartTotal,
              itemCount: _cartItemCount,
              onTap: _showCartSheet,
            ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadMenu,
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              children: [
                if (_hasWifi && !showSkeleton)
                  _WifiCard(
                    ssid: wifiName,
                    password: wifiPassword,
                  ),
                if (showSkeleton)
                  ...List.generate(4, (_) => const _MenuPlaceholderCard())
                else if (_menuItems.isEmpty)
                  _EmptyMenuCard(
                    onRefresh: _loadMenu,
                  )
                else
                  ..._menuItems
                      .map((item) => _buildMenuCard(item))
                      .toList(),
                const SizedBox(height: 120),
              ],
            ),
          ),
          if (_isLoading && !_hasLoadedOnce)
            const Center(child: CircularProgressIndicator()),
          if (_isLoading && _hasLoadedOnce)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(Map<String, dynamic> item) {
    final isAvailable = item['available'] == true;
    final key = _itemKey(item);
    final qty = _cart[key] ?? 0;
    final price = (item['price'] ?? 0).toDouble();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: qty > 0 ? const Color(0xFF4A0E1A) : Colors.transparent,
          width: qty > 0 ? 1.2 : 0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  'Rs. ${price.toStringAsFixed(2)}',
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
              (item['description'] ?? '').toString().trim().isEmpty
                  ? 'No description provided.'
                  : item['description'],
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? Colors.green.withOpacity(0.12)
                        : Colors.red.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAvailable ? 'Available' : 'Unavailable',
                    style: TextStyle(
                      color: isAvailable ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Row(
                  children: [
                    _StepperButton(
                      icon: Icons.remove,
                      onTap: qty > 0 ? () => _decrementItem(item) : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          qty.toString(),
                          key: ValueKey('$key-$qty'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    _StepperButton(
                      icon: Icons.add,
                      onTap: isAvailable ? () => _incrementItem(item) : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CartSummaryBar extends StatelessWidget {
  const _CartSummaryBar({
    required this.total,
    required this.itemCount,
    required this.onTap,
  });

  final double total;
  final int itemCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4A0E1A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$itemCount item${itemCount == 1 ? '' : 's'} ready',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                'Review · Rs ${total.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuPlaceholderCard extends StatelessWidget {
  const _MenuPlaceholderCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 18,
            width: 140,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 14,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 28,
                width: 90,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              Row(
                children: [
                  Container(
                    height: 32,
                    width: 32,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    height: 32,
                    width: 32,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyMenuCard extends StatelessWidget {
  const _EmptyMenuCard({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.only(top: 60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.restaurant_menu,
            size: 48,
            color: Colors.grey.shade500,
          ),
          const SizedBox(height: 16),
          const Text(
            'Menu coming soon',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please check back in a moment.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: onRefresh,
            child: const Text('Refresh menu'),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 32,
        width: 32,
        decoration: BoxDecoration(
          color: onTap == null
              ? Colors.grey.shade300
              : const Color(0xFF4A0E1A),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Icon(
          icon,
          size: 18,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _WifiCard extends StatelessWidget {
  const _WifiCard({
    required this.ssid,
    this.password,
  });

  final String ssid;
  final String? password;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.wifi, color: Color(0xFF4A0E1A)),
              SizedBox(width: 8),
              Text(
                'Free Wi-Fi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _WifiRow(
            label: 'Network',
            value: ssid,
          ),
          if (password != null && password!.trim().isNotEmpty)
            _WifiRow(
              label: 'Password',
              value: password!,
            ),
        ],
      ),
    );
  }
}

class _WifiRow extends StatelessWidget {
  const _WifiRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$label copied')),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

