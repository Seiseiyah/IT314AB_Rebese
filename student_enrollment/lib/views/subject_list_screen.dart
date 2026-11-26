import 'package:flutter/material.dart';
import '../models/subject.dart';
import '../repositories/subject_repository.dart';

class SubjectListScreen extends StatefulWidget {
  const SubjectListScreen({super.key});

  @override
  State<SubjectListScreen> createState() => _SubjectListScreenState();
}

class _SubjectListScreenState extends State<SubjectListScreen> {
  List<Subject> _subjects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _subjects = await SubjectRepository().fetchAll();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subjects')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSubjectDialog(context),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _subjects.length,
              itemBuilder: (context, index) {
                final s = _subjects[index];
                return ListTile(
                  title: Text('${s.code} - ${s.name}'),
                  subtitle: Text('${s.units} Units'),
                );
              },
            ),
    );
  }

  void _showAddSubjectDialog(BuildContext context) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final unitsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Subject Code'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Subject Name'),
            ),
            TextField(
              controller: unitsCtrl,
              decoration: const InputDecoration(labelText: 'Units'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final subject = Subject(
                code: codeCtrl.text.trim(),
                name: nameCtrl.text.trim(),
                units: int.tryParse(unitsCtrl.text) ?? 3,
              );
              await SubjectRepository().insert(subject);
              if (context.mounted) {
                Navigator.pop(ctx);
                _load();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
