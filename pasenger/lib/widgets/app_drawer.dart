import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  final Map<String, dynamic>? passengerProfile;
  final VoidCallback onEditProfile;
  final VoidCallback onLogout;

  const AppDrawer({
    super.key,
    required this.passengerProfile,
    required this.onEditProfile,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          _buildDrawerHeader(context),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildDrawerItem(
                  icon: Icons.person_outline,
                  text: 'Profile Settings',
                  onTap: onEditProfile,
                ),
                _buildDrawerItem(
                  icon: Icons.payment,
                  text: 'Payment method',
                  onTap: () {},
                ),
                _buildDrawerItem(
                  icon: Icons.history,
                  text: 'Ride History',
                  onTap: () {},
                ),
                _buildDrawerItem(
                  icon: Icons.support_agent,
                  text: 'Support',
                  onTap: () {},
                ),
                const Divider(indent: 16, endIndent: 16),
                _buildDrawerItem(
                  icon: Icons.logout,
                  text: 'Logout',
                  onTap: onLogout,
                  color: Colors.red.shade700,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerHeader(BuildContext context) {
    final String userName = passengerProfile?['name'] ?? 'Guest User';
    final String wallet = passengerProfile?['wallet']?.toString() ?? '0.0';
    final String rating = passengerProfile?['rating']?.toString() ?? 'N/A';
    final String ratingCount =
        passengerProfile?['ratingCount']?.toString() ?? '0';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromARGB(255, 41, 94, 168),
            Color.fromARGB(255, 0, 55, 135),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 35,
            backgroundColor: Colors.white,
            child: Icon(Icons.person, size: 45, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Text(
            userName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildHeaderStat(
                'Wallet',
                'Birr $wallet',
                Icons.account_balance_wallet,
              ),
              _buildHeaderStat('Rating', rating, Icons.star),
              _buildHeaderStat('Trips', ratingCount, Icons.directions_car),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white.withOpacity(0.8), size: 16),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.grey[700], size: 26),
      title: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          color: color ?? Colors.grey[800],
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  // Widget _buildBecomeDriverCard(BuildContext context) {
  //   return Container(
  //     margin: const EdgeInsets.all(16.0),
  //     padding: const EdgeInsets.all(16.0),
  //     decoration: BoxDecoration(
  //       color: const Color(0xFFE6F8F1),
  //       borderRadius: BorderRadius.circular(12.0),
  //     ),
  //     child: Row(
  //       children: [
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               const Text(
  //                 'Become a driver',
  //                 style: TextStyle(
  //                   color: Color(0xFF00B87C),
  //                   fontSize: 16,
  //                   fontWeight: FontWeight.bold,
  //                 ),
  //               ),
  //               const SizedBox(height: 4),
  //               Text(
  //                 'Earn money on your schedule',
  //                 style: TextStyle(color: Colors.grey[700], fontSize: 14),
  //               ),
  //             ],
  //           ),
  //         ),
  //         // You might need to add this asset to your pubspec.yaml and assets folder
  //         Image.asset(
  //           'assets/driver_car.png',
  //           width: 80,
  //           height: 50,
  //           errorBuilder: (context, error, stackTrace) {
  //             return const Icon(
  //               Icons.directions_car,
  //               size: 50,
  //               color: Color(0xFF00B87C),
  //             );
  //           },
  //         ),
  //       ],
  //     ),
  //   );
  // }
}
