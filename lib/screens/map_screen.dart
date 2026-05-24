import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/branch.dart';
import '../models/service.dart' as svc_model;
import '../services/branch_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final BranchService _branchService = BranchService();
  final MapController _mapController = MapController();

  List<Branch> _allBranches = [];
  List<Branch> _filteredBranches = [];
  List<svc_model.Service> _services = [];
  bool _isLoading = true;

  BranchType? _selectedType;
  int? _selectedServiceId;
  Branch? _selectedBranch;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final branches = await _branchService.getActiveBranches();
      final services = await _branchService.getActiveServices();
      setState(() {
        _allBranches = branches;
        _filteredBranches = branches;
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredBranches = _allBranches.where((b) {
        if (_selectedType != null && b.type != _selectedType) return false;
        if (_selectedServiceId != null) {
          if (!b.services.any((s) => s.id == _selectedServiceId)) return false;
        }
        return true;
      }).toList();
      _selectedBranch = null;
    });
  }

  void _clearFilters() {
    setState(() {
      _selectedType = null;
      _selectedServiceId = null;
      _filteredBranches = _allBranches;
      _selectedBranch = null;
    });
  }

  Future<void> _locateMe() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled')),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      final position = await Geolocator.getCurrentPosition();
      _mapController.move(
        LatLng(position.latitude, position.longitude),
        13,
      );

      // Find nearest branch
      if (_filteredBranches.isNotEmpty) {
        Branch? nearest;
        double minDist = double.infinity;
        for (final b in _filteredBranches) {
          final dist = Geolocator.distanceBetween(
            position.latitude, position.longitude, b.latitude, b.longitude,
          );
          if (dist < minDist) {
            minDist = dist;
            nearest = b;
          }
        }
        if (nearest != null) {
          setState(() => _selectedBranch = nearest);
          _mapController.move(LatLng(nearest.latitude, nearest.longitude), 15);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error getting location: $e')),
        );
      }
    }
  }

  Color _getBranchColor(BranchType type) {
    switch (type) {
      case BranchType.retail:
        return Colors.blue;
      case BranchType.corporate:
        return Colors.purple;
      case BranchType.serviceCenter:
        return Colors.green;
      case BranchType.atm:
        return Colors.orange;
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find a Branch'),
        backgroundColor: const Color(0xFFef3e42),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filter Bar
                _buildFilterBar(),
                // Map
                Expanded(
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: const LatLng(23.5880, 58.3829),
                          initialZoom: 7,
                          onTap: (tapPosition, point) => setState(() => _selectedBranch = null),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.geobanklocation.app',
                          ),
                          MarkerLayer(
                            markers: _filteredBranches.map((branch) {
                              final isSelected = _selectedBranch?.id == branch.id;
                              return Marker(
                                point: LatLng(branch.latitude, branch.longitude),
                                width: isSelected ? 50 : 40,
                                height: isSelected ? 50 : 40,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() => _selectedBranch = branch);
                                    _mapController.move(
                                      LatLng(branch.latitude, branch.longitude),
                                      _mapController.camera.zoom,
                                    );
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: _getBranchColor(branch.type),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected ? Colors.yellow : Colors.white,
                                        width: isSelected ? 3 : 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.3),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      _getBranchIcon(branch.type),
                                      color: Colors.white,
                                      size: isSelected ? 24 : 20,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                      // Branch count badge
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Text(
                            '${_filteredBranches.length} branches',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      // Locate Me button
                      Positioned(
                        top: 8,
                        right: 8,
                        child: FloatingActionButton.small(
                          heroTag: 'locate',
                          onPressed: _locateMe,
                          backgroundColor: Colors.white,
                          child: const Icon(Icons.my_location, color: Color(0xFFef3e42)),
                        ),
                      ),
                      // Selected branch info
                      if (_selectedBranch != null)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: _buildBranchCard(_selectedBranch!),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<BranchType?>(
              initialValue: _selectedType,
              decoration: InputDecoration(
                labelText: 'Branch Type',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                isDense: true,
              ),
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: null, child: Text('All Types')),
                ...BranchType.values.map((t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.displayName, overflow: TextOverflow.ellipsis),
                    )),
              ],
              onChanged: (value) {
                _selectedType = value;
                _applyFilters();
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<int?>(
              initialValue: _selectedServiceId,
              decoration: InputDecoration(
                labelText: 'Service',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                isDense: true,
              ),
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: null, child: Text('All Services')),
                ..._services.map((s) => DropdownMenuItem(
                      value: s.id,
                      child: Text(s.name, overflow: TextOverflow.ellipsis),
                    )),
              ],
              onChanged: (value) {
                _selectedServiceId = value;
                _applyFilters();
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.clear),
            tooltip: 'Clear Filters',
            onPressed: _clearFilters,
          ),
        ],
      ),
    );
  }

  Widget _buildBranchCard(Branch branch) {
    final hasImage = branch.imageUrl != null && branch.imageUrl!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(12),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.55,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header (fixed)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getBranchColor(branch.type),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Icon(_getBranchIcon(branch.type), color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branch.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        branch.nameAr,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    branch.type.displayName,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => setState(() => _selectedBranch = null),
                ),
              ],
            ),
          ),
          // Scrollable body (image + details)
          Flexible(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Branch Image
                    if (hasImage)
                      Image.network(
                        branch.imageUrl!,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
                    // Details
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow(Icons.location_on, branch.address),
                          if (branch.addressAr != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 36),
                              child: Text(
                                branch.addressAr!,
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                          if (branch.phone != null) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => launchUrl(Uri.parse('tel:${branch.phone}')),
                              child: _buildInfoRow(Icons.phone, branch.phone!, color: Colors.blue),
                            ),
                          ],
                          const SizedBox(height: 8),
                          _buildInfoRow(Icons.access_time,
                              'Weekdays: ${branch.workingHoursWeekdays ?? "N/A"}'),
                          _buildInfoRow(Icons.access_time,
                              'Weekend: ${branch.workingHoursWeekend ?? "N/A"}'),
                          if (branch.services.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Available Services',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: branch.services.map((s) {
                                return Chip(
                                  label: Text(s.name, style: const TextStyle(fontSize: 11)),
                                  backgroundColor: const Color(0xFFef3e42).withValues(alpha: 0.1),
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: color ?? Colors.grey[800]),
            ),
          ),
        ],
      ),
    );
  }
}
