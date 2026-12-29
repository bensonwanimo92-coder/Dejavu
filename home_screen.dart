import 'package:flutter/material.dart';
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
  final crops = <String>['Tomato', 'Banana', 'Chilli'];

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

  Widget _home() => ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 100), children: [
    Row(children: [
      const CircleAvatar(backgroundColor: sage, child: Icon(Icons.person, color: forest)),
      const SizedBox(width: 10),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Good morning ☀️', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: ink)),
        Text('Let’s build your future.', style: TextStyle(color: muted, fontSize: 12)),
      ])),
      IconButton(tooltip: 'Ask Benson', onPressed: () => _open(const AskBensonScreen()), icon: const Icon(Icons.auto_awesome, color: forest)),
    ]),
    const SizedBox(height: 16),
    Container(height: 195, padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF16452D), Color(0xFF78905D)])), child: Stack(children: [
      const Positioned(right: 0, bottom: 0, child: Icon(Icons.house_siding, color: Color(0x44FFFFFF), size: 120)),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('MY VISION', style: TextStyle(color: Colors.white70, letterSpacing: 2, fontSize: 10)),
        const SizedBox(height: 12),
        const Text('Plan today,\nbuild tomorrow.', style: TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Your land. Your designs. Your harvest.', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const Spacer(),
        OutlinedButton(onPressed: () => _info('My Vision', 'Your long-term plans and milestones will be managed here.'), style: OutlinedButton.styleFrom(backgroundColor: cream, foregroundColor: forest, side: BorderSide.none), child: const Text('View Vision Board  →')),
      ]),
    ])),
    const SizedBox(height: 20),
    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _shortcut(Icons.home_work_outlined, 'Sketch House', '3 designs', () => _open(_HousePage())),
      _shortcut(Icons.map_outlined, 'Plot Survey', '2 plots', () => _open(const _PlotPage())),
      _shortcut(Icons.spa_outlined, 'What I Planted', '6 crops', () => _open(_PlantingPage(crops: crops))),
      _shortcut(Icons.checklist, 'Requirements', '12 items', () => _open(_PlantingPage(crops: crops))),
    ]),
    const SizedBox(height: 22),
    _heading('My Plans & Projects', 'See all', () => setState(() => tab = 1)),
    const SizedBox(height: 10),
    _plansPreview(),
    const SizedBox(height: 18),
    Row(children: [
      Expanded(child: _panel('Calendar', 'Upcoming activities', Icons.calendar_month, 'Review plot survey and farm requirements.')),
      const SizedBox(width: 10),
      Expanded(child: _panel('Notebook', 'Quick notes', Icons.edit_note, 'Save ideas, measurements and reminders.')),
    ]),
    const SizedBox(height: 20),
    _heading('What I have planted', 'View all', () => _open(_PlantingPage(crops: crops))),
    const SizedBox(height: 10),
    SizedBox(height: 125, child: ListView(scrollDirection: Axis.horizontal, children: crops.map((c) => Container(width: 135, margin: const EdgeInsets.only(right: 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFEAE8DE))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Expanded(child: Center(child: Icon(Icons.spa, color: forest, size: 38))), Text(c, style: const TextStyle(color: ink, fontWeight: FontWeight.bold)), const Text('Growing well', style: TextStyle(color: forest, fontSize: 11))]))).toList())),
    const SizedBox(height: 18),
    Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: sage, borderRadius: BorderRadius.circular(17)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Expected Output', style: TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 18)),
      const Row(children: [Expanded(child: _Metric('120 kg', 'Est. harvest')), Expanded(child: _Metric('₹ 48,500', 'Est. income')), Expanded(child: _Metric('45 days', 'Next harvest'))]),
      FilledButton(onPressed: () => _open(_PlantingPage(crops: crops)), style: FilledButton.styleFrom(backgroundColor: forest), child: const Center(child: Text('See detailed plan  →'))),
    ])),
  ]);

  Widget _shortcut(IconData icon, String title, String subtitle, VoidCallback tap) => InkWell(onTap: tap, child: SizedBox(width: 76, child: Column(children: [
    CircleAvatar(radius: 25, backgroundColor: sage, child: Icon(icon, color: forest)),
    const SizedBox(height: 6), Text(title, textAlign: TextAlign.center, style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.bold)),
    Text(subtitle, style: const TextStyle(color: muted, fontSize: 9)),
  ])));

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
    const CircleAvatar(radius: 35, backgroundColor: sage, child: Icon(Icons.person, color: forest, size: 38)),
    _Tile(Icons.account_circle_outlined, 'Personal details', 'Edit your name, photo and bio', () => _open(const ProfileEditorScreen())),
    _Tile(Icons.menu_book_outlined, 'Plans notebook', 'Write and organise your plans', () => _open(const PlansNotebookScreen())),
    _Tile(Icons.auto_awesome, 'Ask Wanimoo AI', 'Your planning and coding assistant', () => _open(const AskBensonScreen())),
  ]);

  void _quickAdd() => showModalBottomSheet(context: context, backgroundColor: cream, showDragHandle: true, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Padding(padding: EdgeInsets.all(12), child: Text('Create something new', style: TextStyle(color: ink, fontSize: 19, fontWeight: FontWeight.bold))),
    _Tile(Icons.folder_outlined, 'New project', 'House, business or development', () { Navigator.pop(context); _create('Project'); }),
    _Tile(Icons.map_outlined, 'Add a plot', 'Land record and survey', () { Navigator.pop(context); _create('Plot'); }),
    _Tile(Icons.spa_outlined, 'Planting plan', 'Crops, requirements and harvest', () { Navigator.pop(context); _open(_PlantingPage(crops: crops)); }),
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

  Widget _plansPreview() => StreamBuilder<List<Map<String, dynamic>>>(
    stream: _planner.watchPlans(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const SizedBox(height: 72, child: Center(child: CircularProgressIndicator(color: forest)));
      }
      final plans = snapshot.data ?? [];
      if (plans.isEmpty) {
        return _panel('Your plans will appear here', 'Start building your future', Icons.folder_open, 'Use the + button to save your first project, plot or goal.');
      }
      return Column(children: plans.take(2).map((plan) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _savedPlanTile(plan),
      )).toList());
    },
  );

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
  void _info(String title, String body) => showDialog(context: context, builder: (context) => AlertDialog(backgroundColor: cream, title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))]));
  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class _PlantingPage extends StatelessWidget {
  const _PlantingPage({required this.crops});
  final List<String> crops;
  @override
  Widget build(BuildContext context) => _Page(title: 'Planting Plan', subtitle: 'Green Valley Plot • Kolar', children: [
    const Text('What I have planted', style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.bold)),
    const Text('6 crops • 0.8 acre • Season: June – August', style: TextStyle(color: muted)),
    ...crops.map((c) => Card(color: Colors.white, child: ListTile(leading: const CircleAvatar(backgroundColor: sage, child: Icon(Icons.spa, color: forest)), title: Text(c, style: const TextStyle(color: ink, fontWeight: FontWeight.bold)), subtitle: const Text('Growing well • Harvest plan')))),
    const SizedBox(height: 14),
    const Text('Area Requirements', style: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.bold)),
    ...['Soil & manure', 'Drip irrigation', 'Seeds & saplings', 'Fertiliser (NPK)', 'Mulch & stakes', 'Natural pest spray'].asMap().entries.map((e) => CheckboxListTile(value: e.key < 3, onChanged: (_) {}, activeColor: forest, title: Text(e.value, style: const TextStyle(color: ink)), contentPadding: EdgeInsets.zero)),
    const Text('Expected Output', style: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.bold)),
    const Row(children: [Expanded(child: _Metric('120 kg', 'Est. harvest')), Expanded(child: _Metric('₹ 48,500', 'Est. income')), Expanded(child: _Metric('45 days', 'Next harvest'))]),
  ]);
}

class _PlotPage extends StatelessWidget {
  const _PlotPage();
  @override
  Widget build(BuildContext context) => _Page(title: 'Plot Survey', subtitle: 'Green Valley Plot • 0.8 acre', children: [
    Container(height: 210, decoration: BoxDecoration(color: const Color(0xFFDDE8D1), borderRadius: BorderRadius.circular(18)), child: const Center(child: Icon(Icons.satellite_alt, color: forest, size: 90))),
    const Row(children: [Expanded(child: _Metric('0.8 acre', 'Total area')), Expanded(child: _Metric('82 × 52 m', 'Dimensions'))]),
    const _Detail('Soil', 'Red sandy loam'), const _Detail('Water', 'Borewell + pond'), const _Detail('Road access', '4 m wide • East side'), const _Detail('Lease', 'Active • 2 years'),
  ]);
}

class _HousePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Page(title: 'Sketch House', subtitle: 'Dream Home – Plot A', children: [
    Container(height: 210, decoration: BoxDecoration(color: const Color(0xFFE9E8DF), borderRadius: BorderRadius.circular(18)), child: const Center(child: Icon(Icons.architecture, color: forest, size: 95))),
    const Text('Concept 02 • 3 bedrooms • 180 m²', style: TextStyle(color: ink, fontWeight: FontWeight.bold)),
    const _Detail('Living room', '18.0 m²'), const _Detail('Kitchen', '10.8 m²'), const _Detail('Bedroom 1', '11.9 m²'), const _Detail('Bedroom 2', '9.9 m²'), const _Detail('Materials', 'Brick • Tile • Polished concrete'),
    const _Metric('₹ 32,40,000', 'Illustrative cost estimate'),
    FilledButton(onPressed: () => _info(context, 'Floor plan editor', 'Drawing, room measurements and 3D preview are the next design milestone.'), style: FilledButton.styleFrom(backgroundColor: forest), child: const Text('Open floor plan tools')),
  ]);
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
class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label); final String value, label;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(7), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(color: forest, fontWeight: FontWeight.bold, fontSize: 15)), Text(label, style: const TextStyle(color: muted, fontSize: 10))]));
}
class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value); final String label, value;
  @override
  Widget build(BuildContext context) => ListTile(contentPadding: EdgeInsets.zero, title: Text(label, style: const TextStyle(color: muted, fontSize: 12)), trailing: Text(value, style: const TextStyle(color: ink, fontWeight: FontWeight.w600)));
}
void _info(BuildContext context, String title, String body) => showDialog(context: context, builder: (context) => AlertDialog(backgroundColor: cream, title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))]));
