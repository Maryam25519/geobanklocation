import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/branch.dart';
import '../../models/service.dart' as svc_model;
import '../../services/admin_service.dart';

class AdminBranchesScreen extends StatefulWidget {
  final bool isAdmin;

  const AdminBranchesScreen({super.key, required this.isAdmin});

  @override
  State<AdminBranchesScreen> createState() => _AdminBranchesScreenState();
}

class _AdminBranchesScreenState extends State<AdminBranchesScreen> {
  final AdminService _adminService = AdminService();
  List<Branch> _branches = [];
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
      final branches = await _adminService.getAllBranches();
      final services = await _adminService.getAllServices();
      setState(() {
        _branches = branches;
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  List<Branch> get _filteredBranches {
    if (_searchQuery.isEmpty) return _branches;
    final q = _searchQuery.toLowerCase();
    return _branches.where((b) =>
        b.name.toLowerCase().contains(q) ||
        b.nameAr.contains(q) ||
        b.address.toLowerCase().contains(q) ||
        b.type.displayName.toLowerCase().contains(q)).toList();
  }

  Future<void> _showBranchForm({Branch? branch}) async {
    final nameCtrl = TextEditingController(text: branch?.name ?? '');
    final nameArCtrl = TextEditingController(text: branch?.nameAr ?? '');
    final addressCtrl = TextEditingController(text: branch?.address ?? '');
    final addressArCtrl = TextEditingController(text: branch?.addressAr ?? '');
    final phoneCtrl = TextEditingController(text: branch?.phone ?? '');
    final weekdaysCtrl = TextEditingController(text: branch?.workingHoursWeekdays ?? '');
    final weekendCtrl = TextEditingController(text: branch?.workingHoursWeekend ?? '');

    BranchType selectedType = branch?.type ?? BranchType.retail;
    double lat = branch?.latitude ?? 23.5880;
    double lng = branch?.longitude ?? 58.3829;
    List<int> selectedServiceIds = branch?.serviceIds.toList() ?? [];

    // Image state
    Uint8List? pickedImageBytes;
    String? pickedImageName;
    String? existingImageUrl = branch?.imageUrl;
    bool removeImage = false;

    final formKey = GlobalKey<FormState>();
    final imagePicker = ImagePicker();

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(branch == null ? 'Add Branch' : 'Edit Branch'),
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
                      decoration: const InputDecoration(labelText: 'Branch Name *'),
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: nameArCtrl,
                      decoration: const InputDecoration(labelText: 'Branch Name (Arabic) *'),
                      textDirection: TextDirection.rtl,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<BranchType>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Branch Type *'),
                      items: BranchType.values.map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.displayName),
                          )).toList(),
                      onChanged: (v) => setDialogState(() => selectedType = v!),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(labelText: 'Address *'),
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: addressArCtrl,
                      decoration: const InputDecoration(labelText: 'Address (Arabic)'),
                      textDirection: TextDirection.rtl,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: weekdaysCtrl,
                      decoration: const InputDecoration(labelText: 'Working Hours (Weekdays)'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: weekendCtrl,
                      decoration: const InputDecoration(labelText: 'Working Hours (Weekend)'),
                    ),
                    const SizedBox(height: 16),

                    // Branch Image Picker
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Branch Image (optional)', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: _buildImagePreview(
                        pickedImageBytes: pickedImageBytes,
                        existingImageUrl: removeImage ? null : existingImageUrl,
                        onPickImage: () async {
                          final picked = await imagePicker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1200,
                            maxHeight: 800,
                            imageQuality: 85,
                          );
                          if (picked != null) {
                            final bytes = await picked.readAsBytes();
                            setDialogState(() {
                              pickedImageBytes = bytes;
                              pickedImageName = picked.name;
                              removeImage = false;
                            });
                          }
                        },
                        onRemoveImage: () {
                          setDialogState(() {
                            pickedImageBytes = null;
                            pickedImageName = null;
                            removeImage = true;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location Picker
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Location (tap on map)', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 200,
                      width: double.infinity,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return FlutterMap(
                              options: MapOptions(
                                initialCenter: LatLng(lat, lng),
                                initialZoom: 10,
                                interactionOptions: const InteractionOptions(
                                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                                ),
                                onTap: (_, point) {
                                  setDialogState(() {
                                    lat = point.latitude;
                                    lng = point.longitude;
                                  });
                                },
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.geobanklocation.app',
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: LatLng(lat, lng),
                                      child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lat: ${lat.toStringAsFixed(7)}, Lng: ${lng.toStringAsFixed(7)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    // Services selection
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Services', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _services.map((s) {
                        final selected = selectedServiceIds.contains(s.id);
                        return FilterChip(
                          label: Text(s.name, style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          onSelected: (v) {
                            setDialogState(() {
                              if (v) {
                                selectedServiceIds.add(s.id);
                              } else {
                                selectedServiceIds.remove(s.id);
                              }
                            });
                          },
                        );
                      }).toList(),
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
                  // Handle image upload
                  String? imageUrl = removeImage ? null : existingImageUrl;

                  if (pickedImageBytes != null && pickedImageName != null) {
                    // Delete old image if replacing
                    if (existingImageUrl != null && existingImageUrl.isNotEmpty) {
                      await _adminService.deleteBranchImage(existingImageUrl);
                    }
                    // Upload new image
                    imageUrl = await _adminService.uploadBranchImage(
                      pickedImageBytes!,
                      pickedImageName!,
                    );
                  } else if (removeImage && existingImageUrl != null && existingImageUrl.isNotEmpty) {
                    // Delete old image without replacement
                    await _adminService.deleteBranchImage(existingImageUrl);
                  }

                  final data = {
                    'name': nameCtrl.text,
                    'name_ar': nameArCtrl.text,
                    'type': selectedType.value,
                    'latitude': lat,
                    'longitude': lng,
                    'address': addressCtrl.text,
                    'address_ar': addressArCtrl.text.isNotEmpty ? addressArCtrl.text : null,
                    'phone': phoneCtrl.text.isNotEmpty ? phoneCtrl.text : null,
                    'working_hours_weekdays': weekdaysCtrl.text.isNotEmpty ? weekdaysCtrl.text : null,
                    'working_hours_weekend': weekendCtrl.text.isNotEmpty ? weekendCtrl.text : null,
                    'image_url': imageUrl,
                  };
                  if (branch == null) {
                    await _adminService.createBranch(data, selectedServiceIds);
                  } else {
                    await _adminService.updateBranch(branch.id, data, selectedServiceIds);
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
              child: Text(branch == null ? 'Create' : 'Update'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      _loadData();
    }
  }

  Widget _buildImagePreview({
    Uint8List? pickedImageBytes,
    String? existingImageUrl,
    required VoidCallback onPickImage,
    required VoidCallback onRemoveImage,
  }) {
    // Show picked image (new upload)
    if (pickedImageBytes != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(pickedImageBytes, fit: BoxFit.cover),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Row(
              children: [
                _imageActionButton(Icons.edit, Colors.blue, onPickImage),
                const SizedBox(width: 4),
                _imageActionButton(Icons.delete, Colors.red, onRemoveImage),
              ],
            ),
          ),
        ],
      );
    }

    // Show existing image from Supabase
    if (existingImageUrl != null && existingImageUrl.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              existingImageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image, size: 40, color: Colors.grey[400]),
                    const SizedBox(height: 4),
                    Text('Image failed to load', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Row(
              children: [
                _imageActionButton(Icons.edit, Colors.blue, onPickImage),
                const SizedBox(width: 4),
                _imageActionButton(Icons.delete, Colors.red, onRemoveImage),
              ],
            ),
          ),
        ],
      );
    }

    // No image - show placeholder with upload button
    return InkWell(
      onTap: onPickImage,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            'Tap to add branch image',
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'JPG, PNG, WebP (max 5MB)',
            style: TextStyle(color: Colors.grey[400], fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _imageActionButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4),
          ],
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  Future<void> _toggleBranch(Branch branch) async {
    try {
      final newStatus = await _adminService.toggleBranch(branch.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${branch.name} is now ${newStatus ? "active" : "inactive"}')),
        );
      }
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteBranch(Branch branch) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Branch'),
        content: Text('Are you sure you want to delete "${branch.name}"?'),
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
        // Delete the branch image from storage if it exists
        if (branch.imageUrl != null && branch.imageUrl!.isNotEmpty) {
          await _adminService.deleteBranchImage(branch.imageUrl!);
        }
        await _adminService.deleteBranch(branch.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${branch.name} deleted')),
          );
        }
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Branches'),
        backgroundColor: const Color(0xFFef3e42),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showBranchForm(),
        backgroundColor: const Color(0xFFef3e42),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search branches...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          // Branch list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      itemCount: _filteredBranches.length,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemBuilder: (ctx, index) {
                        final branch = _filteredBranches[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              // Branch image thumbnail
                              if (branch.imageUrl != null && branch.imageUrl!.isNotEmpty)
                                Image.network(
                                  branch.imageUrl!,
                                  height: 120,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const SizedBox.shrink(),
                                ),
                              ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: branch.isActive
                                      ? const Color(0xFFef3e42)
                                      : Colors.grey,
                                  child: Icon(
                                    _getBranchIcon(branch.type),
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  branch.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: branch.isActive ? null : TextDecoration.lineThrough,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(branch.type.displayName,
                                        style: const TextStyle(fontSize: 12)),
                                    Text(
                                      branch.address,
                                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: branch.isActive ? Colors.green[50] : Colors.red[50],
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            branch.isActive ? 'Active' : 'Inactive',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: branch.isActive ? Colors.green[700] : Colors.red[700],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${branch.services.length} services',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                        ),
                                        if (branch.imageUrl != null && branch.imageUrl!.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Icon(Icons.image, size: 14, color: Colors.grey[400]),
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
                                        _showBranchForm(branch: branch);
                                        break;
                                      case 'toggle':
                                        _toggleBranch(branch);
                                        break;
                                      case 'delete':
                                        _deleteBranch(branch);
                                        break;
                                    }
                                  },
                                  itemBuilder: (ctx) => [
                                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(branch.isActive ? 'Deactivate' : 'Activate'),
                                    ),
                                    if (widget.isAdmin)
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete', style: TextStyle(color: Colors.red)),
                                      ),
                                  ],
                                ),
                              ),
                            ],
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

  IconData _getBranchIcon(BranchType type) {
    switch (type) {
      case BranchType.retail:
        return Icons.account_balance;
      case BranchType.corporate:
        return Icons.business;
      case BranchType.serviceCenter:
        return Icons.support_agent;
      case BranchType.atm:
        return Icons.atm;
    }
  }
}
