import 'package:flutter/material.dart';

/// About screen displaying app information
/// Shows app name, purpose, developer, version, and technology stack
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About CashLog'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),

            // App logo
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance_wallet,
                size: 80,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 20),

            // App name
            const Text(
              'CashLog',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Version
            Text(
              'Version 1.0.0',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 30),

            // Purpose section
            _buildInfoCard(
              context,
              icon: Icons.lightbulb_outline,
              title: 'Purpose',
              content:
                  'CashLog is a lightweight personal finance notes app designed to help you quickly track your income, expenses, and financial reminders. Keep your financial life organized with simple, tagged notes.',
            ),
            const SizedBox(height: 16),

            // Developer section
            _buildInfoCard(
              context,
              icon: Icons.person_outline,
              title: 'Developer',
              content:
                  'Developed by a Software Engineering students as a 7th-semester project. Built with passion and dedication to simplify personal finance tracking.',
            ),
            const SizedBox(height: 16),
            _buildInfoCard(
              context,
              icon: Icons.person_outline,
              title: 'Group Members',
              content: 'Muzaffar Ali (2022-KIU-BS2347)\n'
                  'Attiullah (2022-KIU-BS2331)\n'
                  'Muhammad Aqeel (2022-KIU-BS2345)',
            ),

            const SizedBox(height: 16),

            // Technology section
            _buildInfoCard(
              context,
              icon: Icons.code,
              title: 'Technology',
              content:
                  'Built using Flutter framework and Dart programming language. Utilizes Material Design 3 for a modern, clean user interface.',
            ),
            const SizedBox(height: 16),

            // Footer
            Text(
              '© 2025 CashLog. All rights reserved.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
            // const SizedBox(height: 10),
            // Text(
            //   'Design & Develop By Muzaffar Ali',
            //   style: TextStyle(
            //     fontSize: 12,
            //     color: Colors.grey.shade500,
            //   ),
            //   textAlign: TextAlign.center,
            // ),
          ],
        ),
      ),
    );
  }

  /// Helper widget to build info cards
  Widget _buildInfoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: Theme.of(context).primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
