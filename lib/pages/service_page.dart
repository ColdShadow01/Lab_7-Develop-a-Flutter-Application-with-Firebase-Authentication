import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'home_page.dart';

class ServicePage extends StatefulWidget {
  const ServicePage({super.key, this.auth, this.firestore});

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  static const Map<String, IconData> _iconOptions = {
    'build': Icons.build_rounded,
    'cleaning': Icons.cleaning_services_rounded,
    'delivery': Icons.local_shipping_rounded,
    'design': Icons.design_services_rounded,
    'electrical': Icons.electrical_services_rounded,
    'plumbing': Icons.plumbing_rounded,
    'support': Icons.support_agent_rounded,
    'tech': Icons.computer_rounded,
  };

  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      widget.firestore ?? FirebaseFirestore.instance;

  CollectionReference get _servicesRef => _firestore.collection('services');

  IconData _getIcon(String? key) =>
      _iconOptions[key] ?? Icons.miscellaneous_services_rounded;

  Future<void> _logout() async {
    await _auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) =>
            HomePage(auth: widget.auth, firestore: widget.firestore),
      ),
      (route) => false,
    );
  }

  void _openServiceForm({
    String? docId,
    String initialTitle = '',
    String initialDescription = '',
    String initialIcon = 'build',
  }) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: initialTitle);
    final descController = TextEditingController(text: initialDescription);
    String selectedIcon = _iconOptions.containsKey(initialIcon)
        ? initialIcon
        : 'build';
    final isEditing = docId != null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isEditing ? 'Update Service' : 'Add New Service',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Service Title',
                          hintText: 'e.g., Laptop Repair',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Title is required.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: descController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'Describe what this service includes...',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Description is required.'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Choose an Icon',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _iconOptions.entries.map((entry) {
                          final isSelected = selectedIcon == entry.key;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                setSheetState(() => selectedIcon = entry.key),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primary
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primary
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Icon(
                                entry.value,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.darkText,
                                size: 22,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final data = {
                            'title': titleController.text.trim(),
                            'description': descController.text.trim(),
                            'icon': selectedIcon,
                            'updatedAt': FieldValue.serverTimestamp(),
                          };

                          if (isEditing) {
                            await _servicesRef.doc(docId).update(data);
                          } else {
                            await _servicesRef.add({
                              ...data,
                              'createdAt': FieldValue.serverTimestamp(),
                            });
                          }

                          if (!sheetContext.mounted) return;
                          Navigator.pop(sheetContext);
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEditing
                                    ? 'Service updated!'
                                    : 'Service added!',
                              ),
                              backgroundColor: AppTheme.primary,
                            ),
                          );
                        },
                        child: Text(isEditing ? 'Save Changes' : 'Add Service'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(String docId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Service'),
        content: Text('Are you sure you want to delete "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await _servicesRef.doc(docId).delete();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Service deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = _auth.currentUser?.email ?? 'Authenticated User';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ServeFlow Services',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              userEmail,
              style: const TextStyle(fontSize: 12, color: AppTheme.mutedText),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openServiceForm(),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Service'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _servicesRef.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading services: ${snapshot.error}'),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No services yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap "Add Service" below to create your first listing.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.mutedText),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>? ?? {};
              final title = (data['title'] as String?) ?? 'Untitled';
              final description = (data['description'] as String?) ?? '';
              final iconKey = (data['icon'] as String?) ?? 'build';

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCCFBF1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _getIcon(iconKey),
                        color: AppTheme.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            description,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.mutedText,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: AppTheme.primary,
                      tooltip: 'Edit',
                      onPressed: () => _openServiceForm(
                        docId: doc.id,
                        initialTitle: title,
                        initialDescription: description,
                        initialIcon: iconKey,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: Colors.red.shade600,
                      tooltip: 'Delete',
                      onPressed: () => _confirmDelete(doc.id, title),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
