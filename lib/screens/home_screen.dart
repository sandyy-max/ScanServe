import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../services/esewa_gateway.dart';
import 'order_history_screen.dart';
import 'payment_history_screen.dart';
import 'profile_screen.dart';
import 'public_menu_screen.dart';
import 'qr_scanner_screen.dart';
import 'analytics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _apiService = ApiService();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  String? _userType;
  int _currentIndex = 0;
  List<dynamic> _restaurantOrders = [];
  List<dynamic> _menuItems = [];
  bool _isMenuLoading = false;
  static const String _menuQrPrefix = 'scanserve-menu://menu/';
  bool get _isRestaurant => _userType == 'restaurant';

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    setState(() => _isLoading = true);

    final userType = await _apiService.getUserType();
    final response = await _apiService.getProfile();

    setState(() {
      _userType = userType;
      if (response['success']) {
        _userData = response['data'];
      }
      _isLoading = false;
    });

    // Load restaurant extra data
    if (userType == 'restaurant') {
      _loadRestaurantOrders();
      _loadRestaurantMenu();
    }
  }

  Future<void> _loadRestaurantOrders() async {
    final response = await _apiService.getRestaurantOrders();
    if (response['success'] && mounted) {
      setState(() {
        _restaurantOrders = response['data'] ?? [];
      });
    }
  }

  Future<void> _loadRestaurantMenu() async {
    if (!_isRestaurant) return;

    setState(() => _isMenuLoading = true);
    final response = await _apiService.getRestaurantMenu();

    if (mounted) {
      setState(() {
        _menuItems = response['data'] ?? [];
        _isMenuLoading = false;
      });
    }
  }

  Future<void> _saveMenuItem({
    Map<String, dynamic>? item,
    required String name,
    required String description,
    required double price,
    required bool available,
  }) async {
    Map<String, dynamic> response;
    if (item == null) {
      response = await _apiService.addMenuItem(
        name: name,
        description: description.isEmpty ? null : description,
        price: price,
        available: available,
      );
    } else {
      response = await _apiService.updateMenuItem(
        itemId: item['_id'],
        name: name,
        description: description.isEmpty ? null : description,
        price: price,
        available: available,
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Unable to save dish'),
          backgroundColor: response['success'] == true ? Colors.green : Colors.red,
        ),
      );
    }

    if (response['success'] == true) {
      await _loadRestaurantMenu();
    }
  }

  Future<void> _toggleDishAvailability(String itemId, bool available) async {
    final response = await _apiService.toggleMenuItemAvailability(
      itemId: itemId,
      available: available,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Unable to update dish'),
          backgroundColor: response['success'] == true ? Colors.green : Colors.red,
        ),
      );
    }

    if (response['success'] == true) {
      await _loadRestaurantMenu();
    }
  }

  Future<void> _deleteMenuItem(String itemId) async {
    final response = await _apiService.deleteMenuItem(itemId);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Unable to delete dish'),
          backgroundColor: response['success'] == true ? Colors.green : Colors.red,
        ),
      );
    }

    if (response['success'] == true) {
      await _loadRestaurantMenu();
    }
  }

  void _confirmDeleteMenuItem(String itemId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Dish'),
        content: const Text('Are you sure you want to delete this dish?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMenuItem(itemId);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openScanner() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const QRScannerScreen(),
      ),
    );
    if (result != null) {
      await _handleScanResult(result);
    }
  }

  Future<void> _handleScanResult(String rawValue) async {
    final scannedValue = rawValue.trim();
    if (!mounted || scannedValue.isEmpty) return;

    setState(() => _isLoading = true);
    
    final menuIdentifier = _extractMenuIdentifier(scannedValue);
    if (menuIdentifier != null && menuIdentifier.isNotEmpty) {
      setState(() => _isLoading = false);
      _openPublicMenu(menuIdentifier);
      return;
    }

    if (!mounted) {
      setState(() => _isLoading = false);
      return;
    }
    
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Invalid QR code. Please scan a valid menu QR code.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _openPublicMenu(String identifier) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicMenuScreen(
          hotelId: identifier,
        ),
      ),
    );
  }

  String? _extractMenuIdentifier(String source) {
    if (source.isEmpty) return null;
    final normalized = source.trim();

    if (normalized.toLowerCase().startsWith(_menuQrPrefix)) {
      final slug = normalized.substring(_menuQrPrefix.length);
      return slug.isNotEmpty ? slug : null;
    }

    final uri = Uri.tryParse(normalized);
    if (uri == null) return null;

    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    
    int menuIndex = -1;
    for (int i = 0; i < segments.length; i++) {
      if (segments[i].toLowerCase() == 'menu') {
        menuIndex = i;
        break;
      }
    }
    
    if (menuIndex >= 0 && menuIndex + 1 < segments.length) {
      return segments[menuIndex + 1];
    }
    
    if (segments.isNotEmpty && segments.last.isNotEmpty) {
      final lastSegment = segments.last;
      if (lastSegment.length == 24 && RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(lastSegment)) {
        return lastSegment;
      }
      return lastSegment;
    }

    return null;
  }

  String? _getRestaurantIdentifier() {
    final dynamic slug = _userData?['menuSlug'];
    if (slug is String && slug.trim().isNotEmpty) {
      return slug.trim();
    }
    final id = _userData?['_id']?.toString() ?? _userData?['id']?.toString();
    return (id == null || id.isEmpty) ? null : id;
  }

  String _resolvePublicBaseUrl() {
    final base = _apiService.baseUrl;
    return base.endsWith('/api') ? base.substring(0, base.length - 4) : base;
  }

  Future<void> _downloadMenuQrPdf() async {
    final identifier = _getRestaurantIdentifier();
    if (identifier == null) {
      _showSnack('Restaurant info missing. Please reload profile.');
      return;
    }

    final downloadUrl = '${_resolvePublicBaseUrl()}/api/menu/$identifier/qr';
    final uri = Uri.parse(downloadUrl);
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched) {
      _showSnack('Unable to open QR download link.');
    }
  }

  Future<void> _openMenuInBrowser() async {
    final link = _getRestaurantMenuLink();
    if (link == null) {
      _showSnack('Menu link unavailable yet.');
      return;
    }

    final uri = Uri.tryParse(link);
    if (uri == null) {
      _showSnack('Menu link is invalid.');
      return;
    }

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched) {
      _showSnack('Unable to open menu link.');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _getRestaurantMenuLink() {
    final dynamic menuUrl = _userData?['menuUrl'];
    if (menuUrl is String && menuUrl.trim().isNotEmpty) {
      return menuUrl.trim();
    }

    final dynamic menuSlug = _userData?['menuSlug'];
    if (menuSlug is String && menuSlug.trim().isNotEmpty) {
      final base = _apiService.baseUrl;
      final normalizedBase =
          base.endsWith('/api') ? base.substring(0, base.length - 4) : base;
      return '$normalizedBase/menu/${menuSlug.trim()}';
    }

    final id =
        _userData?['_id']?.toString() ?? _userData?['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    return '$_menuQrPrefix$id';
  }

  Future<void> _copyMenuLink(String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    _showSnack('Menu link copied to clipboard');
  }

  void _openEsewaPaymentSheet() {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController();
    final orderIdController =
        TextEditingController(text: 'SS-${DateTime.now().millisecondsSinceEpoch}');
    final remarksController = TextEditingController();
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding:
                  MediaQuery.of(context).viewInsets.add(const EdgeInsets.all(24)),
              child: Form(
                key: formKey,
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
                      'Pay via eSewa',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount (NPR)',
                        prefixIcon: Icon(Icons.currency_rupee),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter amount';
                        }
                        final parsed = double.tryParse(value);
                        if (parsed == null || parsed <= 0) {
                          return 'Enter valid amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: orderIdController,
                      decoration: const InputDecoration(
                        labelText: 'Order ID / Reference',
                        prefixIcon: Icon(Icons.receipt_long),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Order reference is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: remarksController,
                      decoration: const InputDecoration(
                        labelText: 'Remarks (optional)',
                        prefixIcon: Icon(Icons.note_alt_outlined),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isProcessing
                            ? null
                            : () async {
                                if (!(formKey.currentState?.validate() ?? false)) {
                                  return;
                                }
                                final amount =
                                    double.parse(amountController.text.trim());
                                final orderId = orderIdController.text.trim();
                                final remarks = remarksController.text.trim();
                                setSheetState(() => isProcessing = true);
                                try {
                                  await EsewaGateway.launchPayment(
                                    context: this.context,
                                    amount: amount,
                                    orderId: orderId,
                                    remarks:
                                        remarks.isEmpty ? null : remarks,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(modalContext);
                                  if (!mounted) return;
                                  showDialog(
                                    context: this.context,
                                    barrierDismissible: false,
                                    builder: (dialogContext) => AlertDialog(
                                      title: const Row(
                                        children: [
                                          Icon(Icons.info_outline, color: Color(0xFF4A0E1A)),
                                          SizedBox(width: 8),
                                          Text('Payment Instructions'),
                                        ],
                                      ),
                                      content: const Text(
                                        'eSewa app has been opened. Please complete the payment there.\n\n'
                                        'After payment:\n'
                                        '• Return to this app\n'
                                        '• Check Payment History to verify\n'
                                        '• Payment status will update automatically',
                                        style: TextStyle(height: 1.5),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(dialogContext),
                                          child: const Text('Got it', style: TextStyle(color: Color(0xFF4A0E1A))),
                                        ),
                                      ],
                                    ),
                                  );
                                } catch (e) {
                                  if (mounted) {
                                    Navigator.pop(modalContext);
                                    ScaffoldMessenger.of(this.context).showSnackBar(
                                      SnackBar(
                                        content: Text('Payment error: ${e.toString().replaceAll('Exception: ', '')}'),
                                        backgroundColor: Colors.red,
                                        duration: const Duration(seconds: 4),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setSheetState(() => isProcessing = false);
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A0E1A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Proceed to eSewa',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRestaurantQrCard() {
    final link = _getRestaurantMenuLink();
    if (link == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEFF3),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: QrImageView(
                    data: link,
                    size: 96,
                    backgroundColor: Colors.transparent,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF4A0E1A),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF4A0E1A),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Generate & share QR',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4A0E1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Download a printable QR for every table or share the link instantly.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _copyMenuLink(link),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy menu link'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _downloadMenuQrPdf,
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Download QR PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4A0E1A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final identifier = _extractMenuIdentifier(link);
                      if (identifier == null) {
                        _showSnack('Unable to open menu link');
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PublicMenuScreen(
                            hotelId: identifier,
                            restaurantName: _userData?['restaurantName'],
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.auto_fix_high_outlined),
                    label: const Text('View live menu'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4A0E1A),
                      side: const BorderSide(color: Color(0xFF4A0E1A)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openMenuItemSheet({Map<String, dynamic>? item}) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: item?['name'] ?? '');
    final descController = TextEditingController(text: item?['description'] ?? '');
    final priceController = TextEditingController(
      text: item != null ? (item['price']?.toString() ?? '') : '',
    );
    bool available = item?['available'] ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: MediaQuery.of(context).viewInsets.add(const EdgeInsets.all(24)),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item == null ? 'Add Dish' : 'Edit Dish',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Dish Name',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter dish name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descController,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Price (Rs.)',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter price';
                        }
                        final val = double.tryParse(value);
                        if (val == null || val <= 0) {
                          return 'Please enter a valid price';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available'),
                      value: available,
                      onChanged: (val) {
                        setModalState(() => available = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (formKey.currentState?.validate() ?? false) {
                            final price = double.parse(priceController.text);
                            Navigator.pop(context);
                            await _saveMenuItem(
                              item: item,
                              name: nameController.text.trim(),
                              description: descController.text.trim(),
                              price: price,
                              available: available,
                            );
                          }
                        },
                        child: Text(item == null ? 'Add Dish' : 'Save Changes'),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _getUserName() {
    if (_userData == null) return 'User';

    if (_userType == 'customer') {
      return _userData!['username'] ?? _userData!['name'] ?? 'Customer';
    } else {
      return _userData!['restaurantName'] ?? _userData!['contact'] ?? 'Restaurant';
    }
  }

  Widget _buildCustomerHome() {
    final points = _userData?['points'] ?? 0;
    final quickActions = [
      {
        'title': 'Scan to Order',
        'subtitle': 'Access menus instantly',
        'icon': Icons.qr_code_scanner,
        'onTap': () => _openScanner(),
      },
      {
        'title': 'Pay via eSewa',
        'subtitle': 'Secure digital payments',
        'icon': Icons.account_balance_wallet_outlined,
        'onTap': () => _openEsewaPaymentSheet(),
      },
      {
        'title': 'My Orders',
        'subtitle': 'Track your history',
        'icon': Icons.receipt_long,
        'onTap': () => setState(() => _currentIndex = 1),
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFB6C1), Color(0xFFFFE3EC)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF4A0E1A).withOpacity(0.8),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getUserName(),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: const Color(0xFF4A0E1A),
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _StatPill(
                        title: 'Reward Points',
                        value: points.toString(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatPill(
                        title: 'Membership',
                        value: 'Foodie',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Quick actions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ...quickActions.map(
            (action) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _QuickActionButton(
                title: action['title'] as String,
                subtitle: action['subtitle'] as String,
                icon: action['icon'] as IconData,
                onTap: action['onTap'] as VoidCallback,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestaurantHome() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Welcome To',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white.withOpacity(0.85),
                        letterSpacing: 0.8,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  (_userData?['restaurantName'] ?? 'ScanServe Partner').toUpperCase(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Contact: ${_userData?['contact'] ?? '-'}',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withOpacity(0.8),
                        letterSpacing: 0.5,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildRestaurantQrCard(),
        const SizedBox(height: 12),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              ),
            ),
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEF2),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TabBar(
                        indicator: BoxDecoration(
                          color: const Color(0xFF4A0E1A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        labelColor: Colors.white,
                        unselectedLabelColor: const Color(0xFF4A0E1A),
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                        tabs: const [
                          Tab(
                            child: SizedBox(
                              height: 36,
                              child: Center(child: Text('Orders')),
                            ),
                          ),
                          Tab(
                            child: SizedBox(
                              height: 36,
                              child: Center(child: Text('Menu')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildRestaurantOrdersTab(),
                        _buildRestaurantMenuTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRestaurantOrdersTab() {
    if (_restaurantOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No orders yet',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadRestaurantOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _restaurantOrders.length,
        itemBuilder: (context, index) {
          final order = _restaurantOrders[index];
          return _RestaurantOrderCard(order: order);
        },
      ),
    );
  }

  Widget _buildRestaurantMenuTab() {
    if (_isMenuLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_menuItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.restaurant_menu,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No dishes added yet',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openMenuItemSheet(),
                icon: const Icon(Icons.add),
                label: const Text('Add Dish'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A0E1A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openMenuItemSheet(),
              icon: const Icon(Icons.add),
              label: const Text('Add Dish'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A0E1A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadRestaurantMenu,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                return _RestaurantMenuCard(
                  item: item,
                  onToggleAvailability: (value) =>
                      _toggleDishAvailability(item['_id'], value),
                  onEdit: () => _openMenuItemSheet(item: item),
                  onDelete: () => _confirmDeleteMenuItem(item['_id']),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHomeContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_isRestaurant) {
      return _buildRestaurantHome();
    } else {
      return _buildCustomerHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4A0E1A),
      floatingActionButton: _isRestaurant
          ? null
          : FloatingActionButton(
              backgroundColor: Colors.white,
              elevation: 4,
              onPressed: _openScanner,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.qr_code_scanner,
                color: Color(0xFF4A0E1A),
                size: 28,
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      body: SafeArea(
        bottom: false,
        child: _currentIndex == 0
            ? _buildHomeContent()
            : _currentIndex == 1
                ? OrderHistoryScreen(
                    onBack: () => setState(() => _currentIndex = 0),
                  )
                : _currentIndex == 2
                    ? (_isRestaurant
                        ? const AnalyticsScreen()
                        : PaymentHistoryScreen(
                            onBack: () => setState(() => _currentIndex = 0),
                          ))
                    : ProfileScreen(
                        onBack: () => setState(() => _currentIndex = 0),
                      ),
      ),
      // Bottom Navigation - Fixed overflow
      bottomNavigationBar: SafeArea(
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(26),
            topRight: Radius.circular(26),
          ),
          child: Container(
            height: 86,
            color: Colors.white,
            child: BottomAppBar(
              color: Colors.transparent,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _NavBarItem(
                      icon: Icons.home_filled,
                      label: 'Home',
                      isSelected: _currentIndex == 0,
                      onTap: () => setState(() => _currentIndex = 0),
                    ),
                    _NavBarItem(
                      icon: Icons.history_toggle_off,
                      label: 'Orders',
                      isSelected: _currentIndex == 1,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                    _NavBarItem(
                      icon: _isRestaurant ? Icons.analytics : Icons.receipt_long,
                      label: _isRestaurant ? 'Analytics' : 'Payments',
                      isSelected: _currentIndex == 2,
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                    _NavBarItem(
                      icon: Icons.person_outline,
                      label: 'Profile',
                      isSelected: _currentIndex == 3,
                      onTap: () => setState(() => _currentIndex = 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEF2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: const Color(0xFF4A0E1A)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A0E1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF4A0E1A)),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String title;
  final String value;

  const _StatPill({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF4A0E1A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color activeColor = const Color(0xFF4A0E1A);
    final Color inactiveColor = Colors.grey.shade500;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? activeColor : inactiveColor,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? activeColor : inactiveColor,
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _RestaurantOrderCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _RestaurantOrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final orderId = order['_id']?.toString().substring(0, 8) ?? 'N/A';
    final total = order['total']?.toString() ?? '0';
    final status = order['status'] ?? 'pending';
    final customerName = order['customerName'] ?? 'Unknown Customer';
    final customerPhone = order['customerPhone'] ?? 'N/A';
    final date = order['createdAt'] != null
        ? DateTime.parse(order['createdAt']).toString().substring(0, 10)
        : 'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #$orderId',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Customer: $customerName',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Phone: $customerPhone',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: _getStatusColor(status),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Date: $date',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                Text(
                  'Total: Rs. $total',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF5C1F2A),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'confirmed':
      case 'preparing':
      case 'ready':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class _RestaurantMenuCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final ValueChanged<bool> onToggleAvailability;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RestaurantMenuCard({
    required this.item,
    required this.onToggleAvailability,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAvailable = item['available'] == true;
    final String price = (item['price'] ?? 0).toString();
    final String description = (item['description'] ?? '').toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name'] ?? 'Untitled Dish',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description.isEmpty ? 'No description provided' : description,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Rs. $price',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF4A0E1A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isAvailable ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isAvailable ? 'Available' : 'Unavailable',
                        style: TextStyle(
                          color: isAvailable ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: isAvailable,
                      activeThumbColor: const Color(0xFF4A0E1A),
                      activeTrackColor: const Color(0x804A0E1A),
                      onChanged: onToggleAvailability,
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: onEdit,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: onDelete,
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

