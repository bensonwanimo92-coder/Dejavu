import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _green = Color(0xFF205D3B);
const _paper = Color(0xFFF8F6EE);
const _ink = Color(0xFF203B2C);

/// Account-private notebook for free-form plans and working notes.
class PlansNotebookScreen extends StatefulWidget {
  const PlansNotebookScreen({super.key});
  @override
  State<PlansNotebookScreen> createState() => _PlansNotebookScreenState();
}

class _PlansNotebookScreenState extends State<PlansNotebookScreen> {
  CollectionReference<Map<String, dynamic>> get _notes {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to use your notebook.');
    return FirebaseFirestore.instance.collection('users').doc(user.uid).collection('planNotes');
  }

  Future<void> _edit({String? id, Map<String, dynamic>? note}) async {
    final title = TextEditingController(text: note?['title'] as String? ?? '');
    final body = TextEditingController(text: note?['body'] as String? ?? '');
    String category = note?['category'] as String? ?? 'General';
    bool saving = false;
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: _paper, showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) {
        Future<void> save() async {
          if (saving) return;
          if (title.text.trim().isEmpty && body.text.trim().isEmpty) {
            Navigator.pop(sheetContext);
            return;
          }
          setSheetState(() => saving = true);
          try {
            final payload = <String, dynamic>{
              'title': title.text.trim().isEmpty ? 'Untitled note' : title.text.trim(),
              'body': body.text,
              'category': category,
              'updatedAt': FieldValue.serverTimestamp(),
              if (id == null) 'createdAt': FieldValue.serverTimestamp(),
            };
            if (id == null) {
              await _notes.add(payload);
            } else {
              await _notes.doc(id).set(payload, SetOptions(merge: true));
            }
            if (sheetContext.mounted) Navigator.pop(sheetContext);
          } catch (error) {
            setSheetState(() => saving = false);
            if (mounted) {
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text('Could not save note: $error')),
              );
            }
          }
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * .82,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(id == null ? 'New plan note' : 'Edit note',
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: _ink))),
                TextButton(onPressed: saving ? null : () => Navigator.pop(sheetContext), child: const Text('Close')),
              ]),
              const SizedBox(height: 12),
              TextField(controller: title, maxLength: 120,
                decoration: const InputDecoration(labelText: 'Title', hintText: 'Give this page a name')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Notebook section'),
                items: const ['General', 'Project', 'House design', 'Land & plots', 'Farming', 'Budget', 'Ideas', 'Meeting']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: saving ? null : (v) { if (v != null) setSheetState(() => category = v); },
              ),
              const SizedBox(height: 12),
              Expanded(child: TextField(
                controller: body, expands: true, minLines: null, maxLines: null,
                keyboardType: TextInputType.multiline, textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(fontSize: 16, height: 1.55, color: _ink),
                decoration: InputDecoration(
                  hintText: 'Write your plan freely…\n\nIdeas, room lists, measurements, materials, costs, tasks, timelines and anything else.',
                  alignLabelWithHint: true, filled: true, fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              )),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_outlined),
                label: Text(saving ? 'Saving…' : 'Save to my notebook'),
                style: FilledButton.styleFrom(backgroundColor: _green, padding: const EdgeInsets.symmetric(vertical: 15)),
              ),
            ]),
          ),
        );
      }),
    );
    title.dispose();
    body.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _paper,
    appBar: AppBar(
      backgroundColor: _paper, foregroundColor: _ink, elevation: 0,
      title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Plans Notebook', style: TextStyle(fontWeight: FontWeight.bold)),
        Text('Write, organise and keep your ideas', style: TextStyle(fontSize: 11, color: Colors.black54)),
      ]),
      actions: [IconButton(tooltip: 'New note', onPressed: () => _edit(), icon: const Icon(Icons.add, color: _green, size: 28))],
    ),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: _green, foregroundColor: Colors.white,
      onPressed: () => _edit(), icon: const Icon(Icons.edit_note), label: const Text('Write a plan'),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _notes.orderBy('updatedAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Notebook could not load. Check your connection and Firestore permissions.\n\n${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          ));
        }
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: _green));
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.menu_book_outlined, size: 72, color: _green),
            const SizedBox(height: 14),
            const Text('Your notebook starts here', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: _ink)),
            const SizedBox(height: 8),
            const Text('Create pages for house plans, project ideas, land measurements, budgets and anything you want to remember.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Create first page'), style: FilledButton.styleFrom(backgroundColor: _green)),
            ]),
          ));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final title = data['title'] as String? ?? 'Untitled note';
            final body = data['body'] as String? ?? '';
            final category = data['category'] as String? ?? 'General';
            return Card(
              color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const CircleAvatar(backgroundColor: Color(0xFFE8EEDC), child: Icon(Icons.description_outlined, color: _green)),
                title: Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.bold)),
                subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text('$category  •  ${body.trim().isEmpty ? 'No writing yet' : body.trim().replaceAll(RegExp(r'\s+'), ' ')}', maxLines: 2, overflow: TextOverflow.ellipsis)),
                onTap: () => _edit(id: doc.id, note: data),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') _edit(id: doc.id, note: data);
                    if (value == 'delete') await _notes.doc(doc.id).delete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
