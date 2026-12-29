import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/future_planner_service.dart';
import 'ask_benson_screen.dart';
import 'plans_notebook_screen.dart';
import 'profile_editor_screen.dart';

const forest = Color(0xFF205D3B);
const cream = Color(0xFFF8F6EE);
const sage = Color(0xFFE8EEDC);
const ink = Color(0xFF203B2C);
const muted = Color(0xFF718071);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  final _planner = FuturePlannerService();

  @override
  Widget build(BuildContext context) {
    final pages = [_home(), _projects(), _plots(), _profile()];
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: forest, foregroundColor: Colors.white,
        onPressed: _quickAdd, child: const Icon(Icons.add, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: cream, shape: const CircularNotchedRectangle(), notchMargin: 8,
        child: SizedBox(height: 62, child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _nav(Icons.home_outlined, 'Home', 0),
            _nav(Icons.folder_outlined, 'Projects', 1),
            const SizedBox(width: 42),
            _nav(Icons.map_outlined, 'Plots', 2),
            _nav(Icons.person_outline, 'Profile', 3),
          ],
        )),
      ),
    );
  }

  Widget _nav(IconData icon, String label, int index) => InkWell(
    onTap: () => setState(() => tab = index),
    child: SizedBox(width: 64, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: tab == index ? forest : muted),
      Text(label, style: TextStyle(fontSize: 11, color: tab == index ? forest : muted, fontWeight: tab == index ? FontWeight.bold : FontWeight.normal)),
    ])),
  );

  Widget _home() => StreamBuilder<List<Map<String, dynamic>>>(
    stream: _planner.watchPlans(),
    builder: (context, snapshot) {
      final records = snapshot.data ?? [];
      final projects = records.where((p) => p['category'] == 'project' || p['category'] == 'house').length;
      final plots = records.where((p) => p['category'] == 'plot').length;
      final planting = records.where((p) => p['category'] == 'planting').length;
      return ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 100), children: [
        Row(children: [
          const CircleAvatar(backgroundColor: sage, child: Icon(Icons.person, color: forest)),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your workspace', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: ink)),
            Text('Record ideas, plan projects and develop your land.', style: TextStyle(color: muted, fontSize: 12)),
          ])),
          IconButton(tooltip: 'Ask Wanimoo', onPressed: () => _open(const AskBensonScreen()), icon: const Icon(Icons.auto_awesome, color: forest)),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _workspaceStat('Projects', projects.toString(), Icons.folder_outlined)),
          const SizedBox(width: 8),
          Expanded(child: _workspaceStat('Plots', plots.toString(), Icons.map_outlined)),
          const SizedBox(width: 8),
          Expanded(child: _workspaceStat('Planting plans', planting.toString(), Icons.spa_outlined)),
        ]),
        const SizedBox(height: 18),
        _heading('Create and write', 'Open notebook', () => _open(const PlansNotebookScreen())),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _actionCard(Icons.note_add_outlined, 'Write a plan', 'Open notebook', () => _open(const PlansNotebookScreen()))),
          const SizedBox(width: 10),
          Expanded(child: _actionCard(Icons.add_box_outlined, 'New project', 'Save a project', () => _create('Project'))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _actionCard(Icons.add_location_alt_outlined, 'Add a plot', 'Record land data', _createPlot)),
          const SizedBox(width: 10),
          Expanded(child: _actionCard(Icons.spa_outlined, 'Planting plan', 'Save crop plans', () => _create('Planting plan'))),
        ]),
        const SizedBox(height: 22),
        _heading('Your saved records', 'See all', () => setState(() => tab = 1)),
        const SizedBox(height: 8),
        if (snapshot.connectionState == ConnectionState.waiting)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: forest)))
        else if (snapshot.hasError)
          _panel('Records unavailable', 'Account data', Icons.cloud_off, 'Check your connection and Firestore permissions.')
        else if (records.isEmpty)
          _panel('No saved records yet', 'Start with your own data', Icons.folder_open, 'Create a project, record a plot or write your first plan in the notebook.')
        else
          ...records.take(4).map(_savedPlanTile),
        const SizedBox(height: 18),
        InkWell(
          onTap: () => _open(const PlansNotebookScreen()),
          borderRadius: BorderRadius.circular(16),
          child: _panel('Plans Notebook', 'Your private writing space', Icons.menu_book_outlined, 'Write detailed plans, ideas, budgets and measurements. Pages are saved to your account.'),
        ),
      ]);
    },
  );

  Widget _workspaceStat(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
    child: Column(children: [
      Icon(icon, color: forest),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.bold)),
      Text(label, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 10)),
    ]),
  );

  Widget _actionCard(IconData icon, String title, String subtitle, VoidCallback action) => InkWell(
    onTap: action, borderRadius: BorderRadius.circular(15),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Row(children: [
        CircleAvatar(backgroundColor: sage, child: Icon(icon, color: forest)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 12)),
          Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
        ])),
      ]),
    ),
  );

  Widget _heading(String title, String action, VoidCallback tap) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.bold))),
    TextButton(onPressed: tap, child: Text(action, style: const TextStyle(color: forest))),
  ]);

  Widget _panel(String title, String subtitle, IconData icon, String body) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: forest),
      Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.bold)),
      Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
      const SizedBox(height: 8),
      Text(body, style: const TextStyle(color: muted, fontSize: 11)),
    ]),
  );

  Widget _projects() => _Page(title: 'Projects', subtitle: 'Your saved plans and development goals', children: [
    Align(alignment: Alignment.centerRight, child: FilledButton.icon(
      onPressed: () => _create('Project'),
      icon: const Icon(Icons.add),
      label: const Text('New project'),
      style: FilledButton.styleFrom(backgroundColor: forest),
    )),
    StreamBuilder<List<Map<String, dynamic>>>(
      stream: _planner.watchPlans(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator(color: forest)));
        }
        if (snapshot.hasError) {
          return _panel('Could not load plans', 'Firestore', Icons.cloud_off, 'Check your connection and account permissions, then retry.');
        }
        final plans = snapshot.data ?? [];
        if (plans.isEmpty) {
          return _panel('Your workspace is ready', 'Start with one goal', Icons.folder_open, 'Create a project, plot, house design or planting plan. Your records will be saved to your account.');
        }
        return Column(children: plans.map((plan) => _savedPlanTile(plan)).toList());
      },
    ),
  ]);

  Widget _plots() => _Page(title: 'Plots', subtitle: 'Your saved land records and measurements', children: [
    Align(alignment: Alignment.centerRight, child: FilledButton.icon(
      onPressed: _createPlot,
      icon: const Icon(Icons.add_location_alt_outlined),
      label: const Text('Add plot'),
      style: FilledButton.styleFrom(backgroundColor: forest),
    )),
    StreamBuilder<List<Map<String, dynamic>>>(
      stream: _planner.watchPlans(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: forest)));
        }
        if (snapshot.hasError) {
          return _panel('Could not load plots', 'Firestore', Icons.cloud_off, 'Check your connection and account permissions.');
        }
        final plots = (snapshot.data ?? []).where((p) => p['category'] == 'plot').toList();
        if (plots.isEmpty) {
          return _panel('No plots saved yet', 'Start your land register', Icons.landscape_outlined, 'Add a plot to save its location and dimensions. Area will be calculated automatically.');
        }
        return Column(children: plots.map((plot) {
          final length = (plot['lengthMetres'] as num?)?.toDouble();
          final width = (plot['widthMetres'] as num?)?.toDouble();
          final area = (plot['areaSqMetres'] as num?)?.toDouble();
          final location = plot['location'] as String? ?? '';
          return Card(color: Colors.white, child: ListTile(
            leading: const CircleAvatar(backgroundColor: sage, child: Icon(Icons.landscape_outlined, color: forest)),
            title: Text(plot['title'] as String? ?? 'Untitled plot', style: const TextStyle(color: ink, fontWeight: FontWeight.w600)),
            subtitle: Text([
              if (length != null && width != null) '${length.toStringAsFixed(1)} m × ${width.toStringAsFixed(1)} m',
              if (area != null) '${area.toStringAsFixed(1)} m²',
              if (location.isNotEmpty) location,
              if (length == null || width == null) 'Dimensions not recorded',
            ].join(' • ')),
            trailing: PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'delete') {
                  try { await _planner.deletePlan(plot['id'] as String); }
                  catch (error) { if (!context.mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete plot: $error'))); }
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete plot'))],
            ),
          ));
        }).toList());
      },
    ),
  ]);

  void _createPlot() {
    final name = TextEditingController();
    final length = TextEditingController();
    final width = TextEditingController();
    final location = TextEditingController();
    final notes = TextEditingController();
    showDialog(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: cream,
      title: const Text('Add a plot'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, maxLength: 100, decoration: const InputDecoration(labelText: 'Plot name')),
        TextField(controller: location, maxLength: 160, decoration: const InputDecoration(labelText: 'Location / area')),
        Row(children: [
          Expanded(child: TextField(controller: length, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Length (m)'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: width, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Width (m)'))),
        ]),
        TextField(controller: notes, maxLength: 1000, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)')),
        const SizedBox(height: 8),
        const Text('Area is calculated as length × width. For irregular boundaries, use a verified survey measurement.', style: TextStyle(color: muted, fontSize: 12)),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final l = double.tryParse(length.text.trim());
            final w = double.tryParse(width.text.trim());
            if (name.text.trim().isEmpty || l == null || w == null || l <= 0 || w <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a plot name and valid length and width in metres.')));
              return;
            }
            try {
              await _planner.createPlot(title: name.text, lengthMetres: l, widthMetres: w, location: location.text, notes: notes.text);
              if (!mounted || !dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plot saved. Area calculated from the dimensions entered.')));
            } catch (error) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save plot: $error')));
            }
          },
          style: FilledButton.styleFrom(backgroundColor: forest),
          child: const Text('Save plot'),
        ),
      ],
    ));
  }

  Widget _profile() => _Page(title: 'Profile', subtitle: 'Your personal workspace', children: [
    StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid ?? '').snapshots(),
      builder: (context, snapshot) {
        final user = FirebaseAuth.instance.currentUser;
        final data = snapshot.data?.data() ?? <String, dynamic>{};
        final displayName = data['displayName'] as String? ?? user?.displayName ?? 'Your profile';
        final email = user?.email ?? '';
        final photoUrl = data['photoUrl'] as String? ?? user?.photoURL;
        return Card(color: Colors.white, child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(radius: 32, backgroundColor: sage,
              backgroundImage: photoUrl == null || photoUrl.isEmpty ? null : NetworkImage(photoUrl),
              child: photoUrl == null || photoUrl.isEmpty ? const Icon(Icons.person, color: forest, size: 34) : null),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(displayName, style: const TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 17)),
              if (email.isNotEmpty) Text(email, style: const TextStyle(color: muted, fontSize: 12)),
              if ((data['bio'] as String? ?? '').isNotEmpty)
                Text(data['bio'] as String, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12)),
            ])),
          ]),
        ));
      },
    ),
    _Tile(Icons.account_circle_outlined, 'Personal details', 'Edit your name, photo and bio', () => _open(const ProfileEditorScreen())),
    _Tile(Icons.menu_book_outlined, 'Plans notebook', 'Write and organise your plans', () => _open(const PlansNotebookScreen())),
    _Tile(Icons.auto_awesome, 'Ask Wanimoo AI', 'Your planning and coding assistant', () => _open(const AskBensonScreen())),
  ]);

  void _quickAdd() => showModalBottomSheet(context: context, backgroundColor: cream, showDragHandle: true, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Padding(padding: EdgeInsets.all(12), child: Text('Create something new', style: TextStyle(color: ink, fontSize: 19, fontWeight: FontWeight.bold))),
    _Tile(Icons.folder_outlined, 'New project', 'House, business or development', () { Navigator.pop(context); _create('Project'); }),
    _Tile(Icons.map_outlined, 'Add a plot', 'Land record and survey', () { Navigator.pop(context); _create('Plot'); }),
    _Tile(Icons.spa_outlined, 'Planting plan', 'Save crops and growing details', () { Navigator.pop(context); _create('Planting plan'); }),
    _Tile(Icons.event_outlined, 'Reminder', 'Record an upcoming activity', () { Navigator.pop(context); _create('Reminder'); }),
    _Tile(Icons.menu_book_outlined, 'Notebook page', 'Write a plan or keep an idea', () { Navigator.pop(context); _open(const PlansNotebookScreen()); }),
  ])));

  void _create(String kind) {
    final controller = TextEditingController();
    final description = TextEditingController();
    final category = switch (kind.toLowerCase()) {
      'plot' => 'plot',
      'planting plan' => 'planting',
      'reminder' => 'reminder',
      _ => 'project',
    };
    showDialog(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: cream,
      title: Text('New $kind'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: controller, maxLength: 100, decoration: InputDecoration(labelText: '$kind name')),
        TextField(controller: description, maxLines: 2, maxLength: 1000, decoration: const InputDecoration(labelText: 'Description (optional)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (controller.text.trim().isEmpty) return;
            try {
              await _planner.createPlan(title: controller.text, category: category, description: description.text);
              if (!mounted || !dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plan saved to your Dejavu workspace.')));
            } catch (error) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save plan: $error')));
            }
          },
          style: FilledButton.styleFrom(backgroundColor: forest),
          child: const Text('Save'),
        ),
      ],
    ));
  }

  Widget _savedPlanTile(Map<String, dynamic> plan) {
    final title = plan['title'] as String? ?? 'Untitled plan';
    final description = plan['description'] as String? ?? '';
    final category = plan['category'] as String? ?? 'project';
    final progress = ((plan['progress'] as num?)?.toDouble() ?? 0).clamp(0, 100) / 100;
    final icon = switch (category) {
      'plot' => Icons.landscape_outlined,
      'planting' => Icons.spa_outlined,
      'house' => Icons.home_work_outlined,
      'reminder' => Icons.event_outlined,
      _ => Icons.folder_outlined,
    };
    return Card(color: Colors.white, elevation: 0, child: ListTile(
      leading: CircleAvatar(backgroundColor: sage, child: Icon(icon, color: forest)),
      title: Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.w600)),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (description.isNotEmpty) Text(description, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: progress, color: forest, backgroundColor: sage, minHeight: 4),
      ]),
      trailing: PopupMenuButton<String>(
        onSelected: (value) async {
          try {
            if (value == 'complete') await _planner.updateProgress(plan['id'] as String, 100);
            if (value == 'delete') await _planner.deletePlan(plan['id'] as String);
          } catch (error) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action failed: $error')));
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'complete', child: Text('Mark complete')),
          PopupMenuItem(value: 'delete', child: Text('Delete plan')),
        ],
      ),
    ));
  }
  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.subtitle, required this.children});
  final String title, subtitle; final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: cream, appBar: AppBar(backgroundColor: cream, foregroundColor: ink, elevation: 0, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), Text(subtitle, style: const TextStyle(fontSize: 11, color: muted))])), body: ListView(padding: const EdgeInsets.all(18), children: children));
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.title, this.subtitle, this.tap);
  final IconData icon; final String title, subtitle; final VoidCallback tap;
  @override
  Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, child: ListTile(onTap: tap, leading: CircleAvatar(backgroundColor: sage, child: Icon(icon, color: forest)), title: Text(title, style: const TextStyle(color: ink, fontWeight: FontWeight.w600)), subtitle: Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)), trailing: const Icon(Icons.chevron_right, color: muted)));
}
