import 'package:flutter/material.dart';
import '../services/api_service.dart';

class OrderHistoryScreen extends StatefulWidget {
  final VoidCallback? onBack;
  
  const OrderHistoryScreen({super.key, this.onBack});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final _apiService = ApiService();
  List<dynamic> _orders = [];
  bool _isLoading = true;
  String? _cancellingOrderId;
  String? _updatingOrderId;
  bool _isRestaurant = false;

  @override
  void initState() {
    super.initState();
    _checkUserType();
  }

  Future<void> _checkUserType() async {
    final userType = await _apiService.getUserType();
    setState(() {
      _isRestaurant = userType == 'restaurant';
    });
    await _loadOrderHistory();
  }

  Future<void> _loadOrderHistory() async {
    setState(() => _isLoading = true);
    
    final response = _isRestaurant
        ? await _apiService.getRestaurantOrders()
        : await _apiService.getOrderHistory();
    
    setState(() {
      if (response['success']) {
        _orders = response['data'] ?? [];
      }
      _isLoading = false;
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _cancelOrder(String orderId) async {
    setState(() => _cancellingOrderId = orderId);
    final response = await _apiService.cancelOrder(orderId);
    if (!mounted) return;
    _showSnack(response['message'] ?? 'Order update received');
    setState(() => _cancellingOrderId = null);
    if (response['success'] == true) {
      await _loadOrderHistory();
    }
  }

  Future<void> _updateOrderStatus(String orderId, String status) async {
    setState(() => _updatingOrderId = orderId);
    final response = await _apiService.updateOrderStatus(
      orderId: orderId,
      status: status,
    );
    if (!mounted) return;
    _showSnack(response['message'] ?? 'Status updated');
    setState(() => _updatingOrderId = null);
    if (response['success'] == true) {
      await _loadOrderHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF5C1F2A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5C1F2A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _isRestaurant ? 'Restaurant Orders' : 'Order History',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _orders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 80,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isRestaurant ? 'No orders received yet' : 'No orders yet',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                )
              : Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: RefreshIndicator(
                    onRefresh: _loadOrderHistory,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _orders.length,
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        final orderId = order['_id']?.toString() ?? '';
                        return _OrderCard(
                          order: order,
                          isRestaurant: _isRestaurant,
                          onCancel: !_isRestaurant && order['status'] == 'pending'
                              ? () => _cancelOrder(orderId)
                              : null,
                          onUpdateStatus: _isRestaurant
                              ? (status) => _updateOrderStatus(orderId, status)
                              : null,
                          isCancelling: _cancellingOrderId == orderId,
                          isUpdating: _updatingOrderId == orderId,
                        );
                      },
                    ),
                  ),
                ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final bool isRestaurant;
  final VoidCallback? onCancel;
  final Function(String)? onUpdateStatus;
  final bool isCancelling;
  final bool isUpdating;

  const _OrderCard({
    required this.order,
    this.isRestaurant = false,
    this.onCancel,
    this.onUpdateStatus,
    this.isCancelling = false,
    this.isUpdating = false,
  });

  @override
  Widget build(BuildContext context) {
    final orderId = order['_id']?.toString().substring(0, 8) ?? 'N/A';
    final total = order['total']?.toString() ?? '0';
    final status = order['status'] ?? 'pending';
    final date = order['createdAt'] != null
        ? DateTime.parse(order['createdAt']).toString().substring(0, 10)
        : 'N/A';
    final List<dynamic> items = order['items'] is List ? order['items'] : [];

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
                Text(
                  'Order #$orderId',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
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
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Date: $date',
              style: TextStyle(color: Colors.grey[600]),
            ),
            if (isRestaurant && order['customerId'] != null) ...[
              const SizedBox(height: 8),
              if (order['customerId'] is Map) ...[
                Text(
                  'Customer: ${order['customerId']['name'] ?? 'N/A'}',
                  style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w500),
                ),
                if (order['customerId']['phoneNumber'] != null)
                  Text(
                    'Phone: ${order['customerId']['phoneNumber']}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
              ] else if (order['customerName'] != null) ...[
                Text(
                  'Customer: ${order['customerName']}',
                  style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w500),
                ),
                if (order['customerPhone'] != null)
                  Text(
                    'Phone: ${order['customerPhone']}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
              ],
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total: Rs. $total',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Color(0xFF5C1F2A),
                  ),
                ),
              ],
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...items.map((item) {
                final name = item['name'] ?? 'Dish';
                final qty = item['quantity'] ?? 0;
                final price = item['price'] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '$qty × $name',
                          style: TextStyle(color: Colors.grey.shade800),
                        ),
                      ),
                      Text('Rs. ${price.toString()}'),
                    ],
                  ),
                );
              }).toList(),
            ],
            if (isRestaurant && onUpdateStatus != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Update Status',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _getStatusButtons(context),
              ),
            ] else if (onCancel != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: isCancelling ? null : onCancel,
                  icon: isCancelling
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cancel_outlined),
                  label: Text(isCancelling ? 'Cancelling...' : 'Cancel order'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _getStatusButtons(BuildContext context) {
    final currentStatus = (order['status'] ?? 'pending').toString().toLowerCase();
    final buttons = <Widget>[];

    final statusFlow = [
      {'status': 'confirmed', 'label': 'Confirm', 'icon': Icons.check_circle_outline, 'color': Colors.blue},
      {'status': 'preparing', 'label': 'Preparing', 'icon': Icons.restaurant, 'color': Colors.orange},
      {'status': 'ready', 'label': 'Ready', 'icon': Icons.done_all, 'color': Colors.purple},
      {'status': 'completed', 'label': 'Complete', 'icon': Icons.check_circle, 'color': Colors.green},
      {'status': 'cancelled', 'label': 'Cancel', 'icon': Icons.cancel, 'color': Colors.red},
    ];

    for (var statusInfo in statusFlow) {
      final status = statusInfo['status'] as String;
      final label = statusInfo['label'] as String;
      final icon = statusInfo['icon'] as IconData;
      final color = statusInfo['color'] as Color;

      if (status == currentStatus) {
        buttons.add(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      } else if (_canTransitionTo(currentStatus, status)) {
        buttons.add(
          OutlinedButton.icon(
            onPressed: isUpdating
                ? null
                : () => onUpdateStatus?.call(status),
            icon: isUpdating
                ? const SizedBox(
                    height: 14,
                    width: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(icon, size: 16),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        );
      }
    }

    return buttons;
  }

  bool _canTransitionTo(String current, String target) {
    if (current == 'cancelled' || current == 'completed') {
      return false;
    }

    final flow = ['pending', 'confirmed', 'preparing', 'ready', 'completed'];
    final currentIndex = flow.indexOf(current);
    final targetIndex = flow.indexOf(target);

    if (currentIndex == -1 || targetIndex == -1) {
      return target == 'cancelled';
    }

    return targetIndex == currentIndex + 1 || target == 'cancelled';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'ready':
        return Colors.purple;
      case 'preparing':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

