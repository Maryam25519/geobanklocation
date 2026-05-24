import 'package:flutter/material.dart';
import '../../models/service.dart' as svc_model;
import '../../services/admin_service.dart';

class AdminServicesScreen extends StatefulWidget {
  final bool isAdmin;

  const AdminServicesScreen({super.key, required this.isAdmin});

  @override
  State<AdminServicesScreen> createState() => _AdminServicesScreenState();
}

class _AdminServicesScreenState extends State<AdminServicesScreen> {
  final AdminService _adminService = AdminService();
  List<svc_model.Service> _services = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final services = await _adminService.getAllServices();
      setState(() {
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  List<svc_model.Service> get _filteredServices {
    if (_searchQuery.isEmpty) return _services;
    final q = _searchQuery.toLowerCase();
    return _services.where((s) =>
        s.name.toLowerCase().contains(q) ||
        s.nameAr.contains(q)).toList();
  }

  Future<void> _showServiceForm({svc_model.Service? service}) async {
    final nameCtrl = TextEditingController(text: service?.name ?? '');
    final nameArCtrl = TextEditingController(text: service?.nameAr ?? '');
    final descCtrl = TextEditingController(text: service?.description ?? '');
    final iconCtrl = TextEditingController(text: service?.iconClass ?? '');
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(service == null ? 'Add Service' : 'Edit Service'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Service Name *'),
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: nameArCtrl,
                    decoration: const InputDecoration(labelText: 'Service Name (Arabic) *'),
                    textDirection: TextDirection.rtl,
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: iconCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Icon Class',
                      hintText: 'e.g. fas fa-credit-card',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final data = {
                  'name': nameCtrl.text,
                  'name_ar': nameArCtrl.text,
                  'description': descCtrl.text.isNotEmpty ? descCtrl.text : null,
                  'icon_class': iconCtrl.text.isNotEmpty ? iconCtrl.text : null,
                };
                if (service == null) {
                  await _adminService.createService(data);
                } else {
                  await _adminService.updateService(service.id, data);
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFef3e42),
              foregroundColor: Colors.white,
            ),
            child: Text(service == null ? 'Create' : 'Update'),
          ),
        ],
      ),
    );

    if (result == true) _loadData();
  }

  Future<void> _toggleService(svc_model.Service service) async {
    try {
      final newStatus = await _adminService.toggleService(service.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${service.name} is now ${newStatus ? "active" : "inactive"}')),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteService(svc_model.Service service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Service'),
        content: Text('Are you sure you want to delete "${service.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _adminService.deleteService(service.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${service.name} deleted')),
        );
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  IconData _getIconForService(String? iconClass) {
    if (iconClass == null) return Icons.miscellaneous_services;
    if (iconClass.contains('money')) return Icons.attach_money;
    if (iconClass.contains('hand')) return Icons.savings;
    if (iconClass.contains('exchange')) return Icons.swap_horiz;
    if (iconClass.contains('user-plus')) return Icons.person_add;
    if (iconClass.contains('file-invoice')) return Icons.description;
    if (iconClass.contains('credit-card')) return Icons.credit_card;
    if (iconClass.contains('coins')) return Icons.currency_exchange;
    if (iconClass.contains('lock')) return Icons.lock;
    if (iconClass.contains('headset')) return Icons.headset_mic;
    if (iconClass.contains('laptop')) return Icons.laptop;
    return Icons.miscellaneous_services;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Services'),
        backgroundColor: const Color(0xFFef3e42),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showServiceForm(),
        backgroundColor: const Color(0xFFef3e42),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search services...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      itemCount: _filteredServices.length,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemBuilder: (ctx, index) {
                        final service = _filteredServices[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: service.isActive
                                  ? const Color(0xFFef3e42)
                                  : Colors.grey,
                              child: Icon(
                                _getIconForService(service.iconClass),
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              service.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: service.isActive ? null : TextDecoration.lineThrough,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(service.nameAr, textDirection: TextDirection.rtl,
                                    style: const TextStyle(fontSize: 12)),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: service.isActive ? Colors.green[50] : Colors.red[50],
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        service.isActive ? 'Active' : 'Inactive',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: service.isActive ? Colors.green[700] : Colors.red[700],
                                        ),
                                      ),
                                    ),
                                    if (service.iconClass != null) ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        service.iconClass!,
                                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) {
                                switch (action) {
                                  case 'edit':
                                    _showServiceForm(service: service);
                                    break;
                                  case 'toggle':
                                    _toggleService(service);
                                    break;
                                  case 'delete':
                                    _deleteService(service);
                                    break;
                                }
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(
                                  value: 'toggle',
                                  child: Text(service.isActive ? 'Deactivate' : 'Activate'),
                                ),
                                if (widget.isAdmin)
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete', style: TextStyle(color: Colors.red)),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
