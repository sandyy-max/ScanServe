import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onBack;
  
  const ProfileScreen({super.key, this.onBack});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _apiService = ApiService();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  String? _userType;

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
  }

  Future<void> _handleLogout() async {
    await _apiService.clearAuth();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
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
        title: const Text(
          'Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: _userData == null
                  ? const Center(child: Text('No profile data'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          // Profile Avatar with decorative background
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFFFFB6C1).withOpacity(0.3),
                                      const Color(0xFFFFC7D3).withOpacity(0.2),
                                    ],
                                  ),
                                ),
                              ),
                              CircleAvatar(
                                radius: 50,
                                backgroundColor: const Color(0xFF5C1F2A),
                                child: Text(
                                  _userType == 'customer'
                                      ? (_userData!['name'] ?? 'U')[0].toUpperCase()
                                      : (_userData!['restaurantName'] ?? 'R')[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 42,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _userType == 'customer'
                                ? (_userData!['name'] ?? 'User')
                                : (_userData!['restaurantName'] ?? 'Restaurant'),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5C1F2A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (_userType == 'customer')
                            Text(
                              _userData!['email'] ?? '',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          const SizedBox(height: 32),

                          // User Info Card
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                              border: Border.all(
                                color: const Color(0xFFFFB6C1).withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF5C1F2A).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.info_outline,
                                        color: Color(0xFF5C1F2A),
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Account Information',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                        color: Color(0xFF5C1F2A),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                if (_userType == 'customer') ...[
                                  _InfoRow(
                                    icon: Icons.person_outline,
                                    label: 'Name',
                                    value: _userData!['name'] ?? 'N/A',
                                  ),
                                  const SizedBox(height: 16),
                                  _InfoRow(
                                    icon: Icons.email_outlined,
                                    label: 'Email',
                                    value: _userData!['email'] ?? 'N/A',
                                  ),
                                  const SizedBox(height: 16),
                                  _InfoRow(
                                    icon: Icons.phone_outlined,
                                    label: 'Phone',
                                    value: _userData!['phoneNumber'] ?? 'N/A',
                                  ),
                                ] else ...[
                                  _InfoRow(
                                    icon: Icons.storefront_outlined,
                                    label: 'Restaurant Name',
                                    value: _userData!['restaurantName'] ?? 'N/A',
                                  ),
                                  const SizedBox(height: 16),
                                  _InfoRow(
                                    icon: Icons.phone_outlined,
                                    label: 'Contact',
                                    value: _userData!['contact'] ?? 'N/A',
                                  ),
                                  const SizedBox(height: 16),
                                  _InfoRow(
                                    icon: Icons.badge_outlined,
                                    label: 'PAN Number',
                                    value: _userData!['panNumber'] ?? 'N/A',
                                  ),
                                  const SizedBox(height: 16),
                                  _InfoRow(
                                    icon: Icons.verified_outlined,
                                    label: 'Verified',
                                    value: _userData!['isVerified'] == true
                                        ? 'Yes'
                                        : 'No',
                                    valueColor: _userData!['isVerified'] == true
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Logout Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    title: const Text(
                                      'Logout',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    content: const Text(
                                        'Are you sure you want to logout?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          _handleLogout();
                                        },
                                        child: const Text(
                                          'Logout',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade400,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 2,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.logout, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Logout',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF5C1F2A).withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFF5C1F2A), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: valueColor ?? const Color(0xFF5C1F2A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

