import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';

/// Support-resource directory (FR-10).
/// IMPORTANT: confirm every number is current before your demo/submission, and add your
/// university's counselling centre details where marked.
class ResourcesScreen extends StatelessWidget {
  const ResourcesScreen({super.key});

  static const _resources = [
    _Resource(
      'Emergency services (Malaysia)',
      '999',
      'If you or someone else is in immediate danger.',
      Icons.local_hospital,
      urgent: true,
    ),
    _Resource(
      'Befrienders Kuala Lumpur',
      '03-7627 2929',
      'Free, confidential emotional support, 24 hours.',
      Icons.phone_in_talk,
    ),
    _Resource(
      'Talian HEAL (Ministry of Health)',
      '15555',
      'Mental health and psychosocial support line.',
      Icons.health_and_safety,
    ),
    _Resource(
      'Talian Kasih',
      '15999',
      'Government helpline for people in distress.',
      Icons.support_agent,
    ),
    _Resource(
      'Employee Assistance Programme (EAP)',
      'Check with HR',
      'For working professionals: many employers offer free, confidential counselling.',
      Icons.work_outline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support resources')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
        children: [
          const Text(
            "You don't have to handle everything alone. Reaching out is a sign of strength.",
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          for (final r in _resources) ...[
            Card(
              child: ListTile(
                leading: Icon(r.icon, color: r.urgent ? WillowColors.riskHigh : WillowColors.leaf),
                title: Text(r.name),
                subtitle: Text('${r.contact}\n${r.description}'),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: 'Copy number',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: r.contact));
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Copied ${r.contact}')));
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          const Text(
            'Willow is a self-awareness tool and does not provide a clinical diagnosis.',
            style: TextStyle(color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Resource {
  final String name;
  final String contact;
  final String description;
  final IconData icon;
  final bool urgent;
  const _Resource(this.name, this.contact, this.description, this.icon, {this.urgent = false});
}
