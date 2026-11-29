import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'chats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  static const titles = ['Chats', 'Moments', 'Calls', 'Settings'];
  Widget page() {
    switch (tab) {
      case 0: return const ChatsScreen();
      case 1: return const _MomentsPage();
      case 2: return const _CallsPage();
      default: return const _SettingsPage();
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titles[tab])),
      body: page(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'Moments'),
          NavigationDestination(icon: Icon(Icons.call_outlined), label: 'Calls'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }
}
class _MomentsPage extends StatelessWidget {
  const _MomentsPage();
  @override Widget build(BuildContext context) => const _FeatureStatePage(
    icon: Icons.auto_awesome, title: 'Moments',
    description: 'Share photos, short videos and updates with the people you choose. Publishing and audience controls are still being built.');
}
class _CallsPage extends StatelessWidget {
  const _CallsPage();
  @override Widget build(BuildContext context) => const _FeatureStatePage(
    icon: Icons.call_outlined, title: 'Calls',
    description: 'Your call history will appear here. Voice and video calling still need a calling service and integration.');
}
class _FeatureStatePage extends StatelessWidget {
  const _FeatureStatePage({required this.icon, required this.title, required this.description});
  final IconData icon; final String title, description;
  @override Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 64, color: const Color(0xff13c6d8)), const SizedBox(height: 16),
      Text(title, style: Theme.of(context).textTheme.headlineSmall), const SizedBox(height: 10),
      Text(description, textAlign: TextAlign.center), const SizedBox(height: 16),
      const Text('Under active development', style: TextStyle(color: Colors.white54)),
    ])));
}
class _SettingsPage extends StatelessWidget {
  const _SettingsPage();
  @override Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();
    final profile = FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots();
    return ListView(padding: const EdgeInsets.all(16), children: [
      StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream: profile, builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final name = (data['displayName'] as String?)?.trim();
          final username = data['username'] as String?;
          return Card(child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(name != null && name.isNotEmpty ? name : 'Your profile'),
            subtitle: Text([if (username != null) '@$username', user.email ?? 'Profile setup pending'].join('\n')),
            isThreeLine: true));
        }),
      const SizedBox(height: 8),
      const ListTile(leading: Icon(Icons.shield_outlined), title: Text('Privacy and security'), subtitle: Text('Privacy controls and safety tools are being integrated.')),
      const ListTile(leading: Icon(Icons.storage_outlined), title: Text('Storage and data'), subtitle: Text('Media and low-data controls are planned.')),
      const ListTile(leading: Icon(Icons.info_outline), title: Text('About De~javu'), subtitle: Text('A messaging app in active development.')),
      const SizedBox(height: 20),
      OutlinedButton.icon(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout), label: const Text('Sign out')),
    ]);
  }
}
