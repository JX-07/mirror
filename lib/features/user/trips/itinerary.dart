import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kakitravel/core/services/trip_service.dart';
import 'package:kakitravel/features/user/trips/itinerary_widgets.dart';
import 'package:kakitravel/features/user/trips/expenses.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/auth_service.dart' show AuthService;

class Itinerary extends StatefulWidget {
  final int tripId;

  const Itinerary({super.key, required this.tripId});

  @override
  State<Itinerary> createState() => _ItineraryState();
}

class _ItineraryState extends State<Itinerary> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  Map<String, dynamic>? _tripDetails;
  late TabController _tabController;
  final ScrollController _galleryScrollController = ScrollController();

  late TextEditingController _titleController;
  final FocusNode _titleFocusNode = FocusNode();

  List<Map<String, dynamic>> _gallery = [];
  bool _isGalleryLoading = false;

  List<Map<String, dynamic>> _members = [];
  bool _isMembersLoading = false;

  List<Map<String, dynamic>> _places = [];
  bool _isPlacesLoading = false;

  int _selectedDay = 1;
  int _selectedTabIndex = 0;

  double _totalSpent = 0.0;
  List<Map<String, dynamic>> _allExpenses = [];
  double _tripTotalExpense = 0; // Total for everyone
  List<Map<String, dynamic>> _settlements = [];
  bool _isTransactionsExpanded = true;
  String _userAccess = 'Viewer';
  bool get _isViewer => _userAccess == 'Viewer';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() => _selectedTabIndex = _tabController.index);
        if (_selectedTabIndex == 0) {
          _fetchItineraryData();
        } else {
          _fetchExpensesData();
        }
      }
    });

    _titleController = TextEditingController();
    _titleFocusNode.addListener(_onTitleFocusChange);

    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _titleFocusNode.removeListener(_onTitleFocusChange);
    _titleFocusNode.dispose();
    super.dispose();
  }

  void _onTitleFocusChange() {
    if (!_titleFocusNode.hasFocus) {
      _updateTitle();
    }
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await _fetchTripDetail();
    await Future.wait([_fetchGallery(), _fetchMembers(), _fetchPlaces()]);
    setState(() => _isLoading = false);
  }

  Future<void> _fetchTripDetail() async {
    try {
      final response = await TripService.getTripDetail(widget.tripId);
      setState(() {
        _tripDetails = response;
        _titleController.text = response['title'] ?? '';
      });
    } catch (e) {
      debugPrint('Error fetching trip details: $e');
    }
  }

  Future<void> _fetchItineraryData() async {
    await Future.wait([
      _fetchGallery(),
      _fetchPlaces(),
    ]);
  }


  // Expenses
  Future<void> _fetchExpensesData() async {
    try {
      final response = await TripService.getTripExpenses(widget.tripId);
      final expenses = response['details'] as List<Map<String, dynamic>>;
      final tripTotal = response['total'] as double;

      // Calculate Total Spent (for current user)
      double myTotal = 0;
      final currentUserId = AuthService.currentUserId;

      for (var expense in expenses) {
        final members = expense['expense_member'] as List;
        for (var m in members) {
          if (m['trip_member_info']?['user']?['id'].toString() == currentUserId) {
            myTotal += (m['amount_pay'] ?? 0).toDouble();
          }
        }
      }

      // Calculate Settlements
      Map<int, Map<String, dynamic>> netBalances = {};

      // Get member ID for this trip
      final myMember = _members.firstWhere((m) => m['user']?['id'].toString() == currentUserId, orElse: () => {});
      final myMemberId = myMember['id'];

      if (myMemberId != null) {
        for (var expense in expenses) {
          final int payerId = expense['paid_by'];
          final List members = expense['expense_member'] as List;

          if (payerId == myMemberId) {
            // I paid, others owe me
            for (var m in members) {
              if (m['settled'] == true) continue;
              final int targetMemberId = m['trip_member'];
              if (targetMemberId != myMemberId) {
                _updateBalance(netBalances, targetMemberId, (m['amount_pay'] ?? 0).toDouble(), m['trip_member_info']?['user']);
              }
            }
          } else {
            // Someone else paid, I or somebody will owe them
            final mySplit = members.firstWhere((m) => m['trip_member'] == myMemberId, orElse: () => null);
            if (mySplit != null && mySplit['settled'] != true) {
              _updateBalance(netBalances, payerId, -(mySplit['amount_pay'] ?? 0).toDouble(), expense['paid_by_member']?['user']);
            }
          }
        }
      }

      setState(() {
        _allExpenses = expenses;
        _totalSpent = myTotal;
        _tripTotalExpense = tripTotal;
        _settlements = netBalances.values.toList();
      });
    } catch (e) {
      debugPrint('Error fetching expenses: $e');
    }
  }

  void _updateBalance(Map<int, Map<String, dynamic>> balances, int memberId, double amount, dynamic userInfo) {
    if (!balances.containsKey(memberId)) {
      balances[memberId] = {
        'memberId': memberId,
        'username': userInfo?['username'] ?? 'Unknown',
        'profile_pic': userInfo?['profile_pic'],
        'amount': 0.0,
      };
    }
    balances[memberId]!['amount'] += (amount);
  }

  void _onAddExpense([Map<String, dynamic>? expenseData]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddExpenseScreen(
          tripId: widget.tripId,
          members: _members,
          expenseData: expenseData,
        ),
      ),
    ).then((_) => _fetchExpensesData());
  }

  Future<void> _toggleSettled(int memberExpenseId, bool settled) async {
    try {
      await TripService.updateSettlementStatus(memberExpenseId, settled);
      _fetchExpensesData();
    } catch (e) {
      debugPrint('Error toggling settlement: $e');
    }
  }

  Future<void> _deleteExpense(int detailId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: const Text('Are you sure you want to delete this expense record? This will remove all associated settlement data as well.'),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')
          ),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child:
              Text('Delete',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)
              ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await TripService.deleteExpense(detailId);
      _fetchExpensesData();
    } catch (e) {
      debugPrint('Error deleting expense: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }
  // end Expenses

  Future<void> _fetchGallery() async {
    setState(() => _isGalleryLoading = true);
    try {
      final response = await TripService.getGallery(widget.tripId);
      setState(() {
        _gallery = response;
        _isGalleryLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching gallery: $e');
      setState(() => _isGalleryLoading = false);
    }
  }

  Future<void> _fetchMembers() async {
    setState(() => _isMembersLoading = true);
    try {
      final response = await TripService.getMembers(widget.tripId);
      setState(() {
        _members = response;

        // Determine current user's access level
        final currentUserId = AuthService.currentUserId;
        final myMember = response.firstWhere(
              (m) => m['user']?['id'].toString() == currentUserId,
          orElse: () => {},
        );
        _userAccess = myMember['access'] ?? 'Viewer';

        _isMembersLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching members: $e');
      setState(() => _isMembersLoading = false);
    }
  }

  Future<void> _fetchPlaces() async {
    if ((_tripDetails?['days'] ?? 0) == 0) {
      setState(() { _places = []; _isPlacesLoading = false; });
      return;
    }

    setState(() => _isPlacesLoading = true);
    try {
      final response = await TripService.getPlaces(widget.tripId, _selectedDay);

      // Create a mutable copy to work with
      List<Map<String, dynamic>> updatedPlaces = List<Map<String, dynamic>>.from(response);

      // Calculate routes for every place that has a transport method
      for (int i = 1; i < updatedPlaces.length; i++) {
        final prevPlace = updatedPlaces[i - 1];
        final currPlace = updatedPlaces[i];

        if (currPlace['transport'] != null) {
          final prevCoords = prevPlace['location']?['coordinates'] as List<dynamic>?;
          final currCoords = currPlace['location']?['coordinates'] as List<dynamic>?;

          if (prevCoords != null && currCoords != null) {
            final route = await TripService.getRouteInfo(
                prevCoords,
                currCoords,
                mode: currPlace['transport']
            );

            // Inject the transient data into the local map
            updatedPlaces[i] = {
              ...updatedPlaces[i],
              'distance': route['distance'],
              'travel_time': route['duration'],
            };
          }
        }
      }

      setState(() {
        _places = updatedPlaces;
        _isPlacesLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching places: $e');
      setState(() => _isPlacesLoading = false);
    }
  }

  Future<void> _updateTitle() async {
    final newTitle = _titleController.text.trim();
    if (newTitle.isEmpty) {
      _titleController.text = _tripDetails?['title'] ?? '';
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title cannot be empty')));
      return;
    }

    if (newTitle == _tripDetails?['title']) return;

    try {
      await TripService.updateTrip(widget.tripId, {'title': newTitle});
      setState(() { _tripDetails?['title'] = newTitle; });
    } catch (e) {
      _titleController.text = _tripDetails?['title'] ?? '';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _pickDate() async {
    final currentStr = _tripDetails?['trip_date'];
    DateTime initialDate = currentStr != null ? DateTime.parse(currentStr) : DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (picked != null) {
      final dateStr = picked.toIso8601String().split('T')[0];
      try {
        await TripService.updateTrip(widget.tripId, {'trip_date': dateStr});
        await TripService.shiftTripDays(widget.tripId, picked);
        setState(() { _tripDetails?['trip_date'] = dateStr; });
        await _loadAllData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update date: $e')));
      }
    }
  }

  Future<void> _deleteTrip() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Trip'),
        content: const Text('Are you sure you want to delete this whole trip? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await TripService.deleteTrip(widget.tripId);
      if (mounted) context.pop();
    } catch (e) {
      debugPrint('Error deleting trip: $e');
      setState(() => _isLoading = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  Future<void> _onAddDay() async {
    final newDayCount = (_tripDetails?['days'] ?? 0) + 1;
    try {
      await TripService.addDay(widget.tripId, newDayCount);
      setState(() {
        _tripDetails?['days'] = newDayCount;
        _selectedDay = newDayCount;
      });
      _fetchPlaces();
    } catch (e) {
      debugPrint('Error adding day: $e');
    }
  }

  Future<void> _addGalleryImage() async {
    if (_places.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add at least one place to the itinerary before adding images.')));
      return;
    }

    // 1. Pick Image (Camera or Gallery)
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await showModalBottomSheet<XFile?>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Gallery'),
              onTap: () async {
                final file = await picker.pickImage(source: ImageSource.gallery);
                if (mounted) Navigator.pop(context, file);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Camera'),
              onTap: () async {
                final file = await picker.pickImage(source: ImageSource.camera);
                if (mounted) Navigator.pop(context, file);
              },
            ),
          ],
        ),
      ),
    );

    if (pickedFile == null) return;
    final String imagePath = pickedFile.path;

    // 2. Pick Place (if multiple)
    Map<String, dynamic>? selectedPlace;
    if (_places.length == 1) {
      selectedPlace = _places.first;
    } else {
      selectedPlace = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Link Image to Place'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _places.length,
              itemBuilder: (context, index) {
                final p = _places[index];
                return ListTile(
                  title: Text(p['location']?['location_name'] ?? 'Place ${index + 1}'),
                  onTap: () => Navigator.pop(context, p),
                );
              },
            ),
          ),
        ),
      );
    }

    if (selectedPlace != null) {
      setState(() => _isGalleryLoading = true);
      try {
        await TripService.uploadGalleryImage(widget.tripId, imagePath, selectedPlace['id'] as int);
        await _fetchGallery();
      } catch (e) {
        debugPrint('Error uploading gallery image: $e');
        setState(() => _isGalleryLoading = false);
      }
    }
  }

  Future<void> _updateRemark(int placeId, String remark) async {
    try {
      await TripService.updatePlace(placeId, {'remarks': remark});
      _loadAllData();
    } catch (e) {
      debugPrint('Error updating remark: $e');
    }
  }

  Future<void> _pickPlaceTime(int placeId) async {
    final TimeOfDay? picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) {
      final timeStr = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      try {
        await TripService.updatePlace(placeId, {'visit_time': timeStr});
        _fetchPlaces();
      } catch (e) {
        debugPrint('Error updating time: $e');
      }
    }
  }

  Future<void> _deletePlace(int placeId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Place'),
        content: const Text('Are you sure you want to remove this place?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await TripService.deletePlace(placeId, _places);
      _fetchPlaces();
    } catch (e) {
      debugPrint('Error deleting place: $e');
    }
  }

  Future<void> _addPlace(int dayNumber) async {
    final List<Map<String, dynamic>> locations = await TripService.getLocations();
    if (!mounted) return;

    final Map<String, dynamic>? selectedLocation = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Place'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: locations.length,
            itemBuilder: (context, index) {
              final loc = locations[index];
              return ListTile(
                leading: Image.network(
                    loc['location_pic'] ?? '',
                    width: 50, height: 50, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.place)
                ),
                title: Text(loc['location_name'] ?? 'Unknown'),
                subtitle: Text(loc['cities']?['city_name'] ?? ''),
                onTap: () => Navigator.pop(context, loc),
              );
            },
          ),
        ),
      ),
    );

    if (selectedLocation != null) {
      try {
        // 1. Resolve Trip Date to find the correct trip_day
        final tripResponse = await Supabase.instance.client
            .from('trip')
            .select('trip_date')
            .eq('id', widget.tripId)
            .single();

        final DateTime startDate = DateTime.parse(tripResponse['trip_date']);
        final dateStr = startDate.add(Duration(days: dayNumber - 1)).toIso8601String().split('T')[0];

        // 2. Get the trip_day record (trip_day.trip → trip.id int8)
        var dayResponse = await Supabase.instance.client
            .from('trip_day')
            .select('id')
            .eq('trip', widget.tripId)
            .eq('date', dateStr)
            .maybeSingle();

        int dayId;

        // 3. Create the day if it doesn't exist (Strict Hierarchy)
        if (dayResponse == null) {
          final newDay = await Supabase.instance.client.from('trip_day').insert({
            'trip': widget.tripId,
            'date': dateStr,
          }).select().single();
          dayId = newDay['id'] as int;
        } else {
          dayId = dayResponse['id'] as int;
        }

        // 4. Insert into trip_place (trip_place.day → trip_day.id int8)
        await TripService.addPlace(
            dayId: dayId,
            locationId: selectedLocation['id'] as int,
            order: _places.length + 1
        );

        _fetchPlaces();
      } catch (e) {
        debugPrint('Error adding place: $e');
      }
    }
  }

  Future<void> _showTransportSelector(Map<String, dynamic> place) async {
    final String? current = place['transport'] as String?;
    final String? selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                current != null ? 'Transport: $current' : 'Select Transport Method',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.directions_car_rounded),
                title: const Text('Car'),
                trailing: current == 'Car' ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, 'Car'),
              ),
              ListTile(
                leading: const Icon(Icons.directions_bus_rounded),
                title: const Text('Bus'),
                trailing: current == 'Bus' ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, 'Bus'),
              ),
              ListTile(
                leading: const Icon(Icons.directions_walk_rounded),
                title: const Text('Walk'),
                trailing: current == 'Walk' ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, 'Walk'),
              ),
              ListTile(
                leading: const Icon(Icons.directions_bike_rounded),
                title: const Text('Bike'),
                trailing: current == 'Bike' ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, 'Bike'),
              ),
            ],
          ),
        );
      },
    );

    if (selected != null) {
      await _updateTransport(place, selected);
    }
  }

  Future<void> _updateTransport(Map<String, dynamic> place, String method) async {
    try {
      await TripService.updatePlace(place['id'] as int, {'transport': method});

      final currentIndex = _places.indexWhere((p) => p['id'] == place['id']);
      String? distance;
      String? duration;

      if (currentIndex > 0) {
        final prevPlace = _places[currentIndex - 1];
        final prevCoords = prevPlace['location']?['coordinates'] as List<dynamic>?;
        final currCoords = place['location']?['coordinates'] as List<dynamic>?;

        if (prevCoords != null && currCoords != null) {
          // Pass the 'method' here to use the correct OSRM profile
          final routeInfo = await TripService.getRouteInfo(prevCoords, currCoords, mode: method);
          distance = routeInfo['distance'];
          duration = routeInfo['duration'];
        }
      }

      setState(() {
        _places[currentIndex] = {
          ..._places[currentIndex],
          'transport': method,
          'distance': distance,
          'travel_time': duration,
        };
      });
    } catch (e) {
      debugPrint('Error updating transport: $e');
    }
  }

  Future<void> _uploadAttachment(int placeId) async {
    FilePickerResult? result = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png']);

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final fileName = result.files.single.name;
      final fileExt = fileName.split('.').last;
      final path = 'attachment/$placeId-${DateTime.now().millisecondsSinceEpoch}.$fileExt';

      try {
        await SupabaseService.client.storage.from('KakiTravel').upload(path, file, fileOptions: const FileOptions(upsert: true));
        final url = SupabaseService.client.storage.from('KakiTravel').getPublicUrl(path);

        String? displayName = await _showInputDialog('Attachment Name', 'Give a name to this attachment', fileName);
        if (displayName == null || displayName.isEmpty) displayName = 'Attachment';

        await TripService.updatePlace(placeId, {'attachment': url, 'attachment_name': displayName});
        _fetchPlaces();
      } catch (e) {
        debugPrint('Error uploading attachment: $e');
      }
    }
  }

  Future<void> _deleteAttachment(Map<String, dynamic> place) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Attachment'),
        content: const Text('Are you sure you want to delete this attachment?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Remove', style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final url = place['attachment'] as String;
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final bucketIndex = segments.indexOf('kakitravel');
      final path = segments.sublist(bucketIndex + 1).join('/');

      await SupabaseService.client.storage.from('kakitravel').remove([path]);
      await TripService.updatePlace(place['id'] as int, {'attachment': null, 'attachment_name': null});
      _fetchPlaces();
    } catch (e) {
      debugPrint('Error deleting attachment: $e');
    }
  }

  Future<String?> _showInputDialog(String title, String hint, String initial) async {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, decoration: InputDecoration(hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, null), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Done')),
        ],
      ),
    );
  }

  void _showGalleryDetail(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (dialogContext) => Scaffold( // Using dialogContext to avoid confusion
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
              onPressed: () => Navigator.pop(dialogContext),
              icon: const Icon(Icons.chevron_left_rounded)
          ),
          actions: [
            if (!_isViewer)
              IconButton(
                onPressed: () async {
                  // 1. Confirm Delete
                  final confirm = await showDialog<bool>(
                    context: dialogContext,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Photo'),
                      content: const Text('Are you sure you want to remove this photo from the gallery?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error))
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    try {
                      // 2. Call Service
                      await TripService.deleteGalleryImage(item['id'], item['pic']);

                    // 3. Close the Detail View
                    if (mounted) Navigator.pop(dialogContext);

                    // 4. Refresh the Gallery List in the main UI
                    _fetchGallery();

                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Photo deleted successfully'))
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error deleting photo: $e'))
                    );
                  }
                }
              },
              icon: Icon(Icons.delete_rounded, color: Theme.of(context).colorScheme.error),
            )
          ],
        ),
        body: Column(
          children: [
            Expanded(child: InteractiveViewer(child: Center(child: Image.network(item['pic'])))),
            Container(
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              color: Colors.black54,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Place: ${item['trip_place']?['location']?['location_name'] ?? 'Unknown'}',
                      style: const TextStyle(color: Colors.white, fontSize: 18)),
                  const SizedBox(height: 8),
                  Text('Uploaded by: ${item['user']?['username'] ?? 'Unknown'}',
                      style: const TextStyle(color: Colors.white70)),
                  Text('Date: ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(item['created_at']))}',
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_tripDetails == null) return const Scaffold(body: Center(child: Text("Trip not found")));

    final String statePic = _tripDetails?['states']?['state_pic'] ?? '';
    final String tripDateRaw = _tripDetails?['trip_date'] ?? 'Select Date';
    String formattedDate = tripDateRaw;
    if (tripDateRaw != 'Select Date') {
      try { formattedDate = DateFormat('dd MMMM yyyy').format(DateTime.parse(tripDateRaw)); } catch (e) {}
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadAllData,
        edgeOffset: 20,
        color: Theme.of(context).colorScheme.primary,
        backgroundColor: Theme.of(context).colorScheme.onPrimary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * 0.35,
                decoration: BoxDecoration(image: DecorationImage(image: NetworkImage(statePic), fit: BoxFit.cover)),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withAlpha(80), Colors.black.withAlpha(100)], stops: const [0.5, 0.7, 1.0]),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                // If we arrived via deep link and can't pop, go to the main screen
                                context.go('/trips');
                              }
                            },
                            icon: const Icon(Icons.chevron_left_rounded)
                          ),
                          const Spacer(),
                          IconButton(onPressed: () {
                            context.push('/itinerary/${widget.tripId}');
                          }, icon: const Icon(Icons.map_rounded)),
                          if (!_isViewer)
                            IconButton(
                              onPressed: () {
                                context.push('/trip_public/${widget.tripId}');
                              },
                              icon: const Icon(Icons.public_rounded)
                            ),
                          if (!_isViewer)
                            IconButton(onPressed: _deleteTrip, icon: Icon(Icons.delete_rounded, color: Theme.of(context).colorScheme.error)),
                        ],
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          spacing: 12,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _titleController,
                              focusNode: _titleFocusNode,
                              readOnly: _isViewer,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, shadows: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 2, offset: const Offset(1, 2))]),
                              decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                              onSubmitted: (_) => _updateTitle(),
                            ),
                            Row(
                              spacing: 16,
                              children: [
                                Text('Start Date', style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: Colors.white, shadows: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 2, offset: const Offset(1, 2))])),
                                Expanded(
                                  child: InkWell(
                                    onTap: _isViewer ? null : _pickDate,
                                    child: Container(
                                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: Colors.black87.withAlpha(80)),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(formattedDate, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white)),
                                          const Icon(Icons.edit_calendar_rounded, color: Colors.white),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              spacing: 20,
                              children: [
                                if (_members.isNotEmpty)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(_members.length > 3 ? 4 : _members.length, (index) {
                                      if (index == 3 && _members.length > 3) {
                                        return Align(widthFactor: 0.7, child: CircleAvatar(radius: 18, backgroundColor: Colors.grey.shade400, child: Text('+${_members.length - 3}', style: const TextStyle(fontSize: 12, color: Colors.white))));
                                      }
                                      final profilePic = _members[index]['user']?['profile_pic'];
                                      return Align(
                                        widthFactor: 0.7,
                                        child: Container(
                                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1)),
                                          child: CircleAvatar(radius: 18, backgroundImage: profilePic != null ? NetworkImage(profilePic) : const AssetImage('assets/images/default_profile.png') as ImageProvider),
                                        ),
                                      );
                                    }),
                                  ),
                                Expanded(
                                  child: Text(
                                    _members.isEmpty ? 'No members yet' : _members.map((m) => m['user']?['username'] ?? 'User').join(', '),
                                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                if (!_isViewer)
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      context.push('/manage_access/${widget.tripId}');
                                    },
                                    label: const Text('Manage'),
                                    icon: const Icon(Icons.manage_accounts_rounded),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Theme.of(context).colorScheme.primary, padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(color: Colors.white),
                child: TabBar(
                  controller: _tabController,
                  labelColor: Theme.of(context).colorScheme.primary,
                  labelStyle: Theme.of(context).textTheme.labelLarge,
                  unselectedLabelColor: Theme.of(context).colorScheme.outline,
                  indicatorColor: Theme.of(context).colorScheme.primary,
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerHeight: 0,
                  tabs: const [
                    Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 10, children: [Icon(Icons.list_alt_rounded), Text('Itinerary')])),
                    Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 10, children: [Icon(Icons.monetization_on_rounded), Text('Expenses')])),
                  ],
                ),
              ),
              _selectedTabIndex == 0
                  ? buildItinerary(
                context,
                galleryController: _galleryScrollController,
                gallery: _gallery,
                isGalleryLoading: _isGalleryLoading,
                totalDays: _tripDetails?['days'] ?? 0,
                selectedDay: _selectedDay,
                onDaySelected: (day) { setState(() => _selectedDay = day); _fetchPlaces(); },
                onAddDay: _onAddDay,
                places: _places,
                isPlacesLoading: _isPlacesLoading,
                onTransportTap: _showTransportSelector,
                onRemarkUpdate: _updateRemark,
                onTimeTap: _pickPlaceTime,
                onDeletePlace: _deletePlace,
                onAddPlace: (day) => _addPlace(day),
                onAddGallery: _addGalleryImage,
                onGalleryTap: _showGalleryDetail,
                onViewAllGallery: () {},
                onAddAttachment: _uploadAttachment,
                onViewAttachment: (place) { _showAttachmentViewer(place); },
                onDeleteAttachment: _deleteAttachment,
                isViewer: _isViewer,
              )
                  : buildExpenses(
                context,
                mySpent: _totalSpent,
                tripTotal: _tripTotalExpense,
                expenses: _allExpenses,
                settlements: _settlements,
                isExpanded: _isTransactionsExpanded,
                onToggleExpanded: () => setState(() => _isTransactionsExpanded = !_isTransactionsExpanded),
                onAddExpense: _onAddExpense,
                onEditExpense: (expense) => _onAddExpense(expense),
                onToggleSettled: _toggleSettled,
                onDeleteExpense: _deleteExpense,
                currentUserId: AuthService.currentUserId ?? '',
                isViewer: _isViewer,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAttachmentViewer(Map<String, dynamic> place) {
    showDialog(
      context: context,
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(place['attachment_name'] ?? 'Attachment'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.chevron_left_rounded)),
        ),
        body: Center(child: InteractiveViewer(child: place['attachment'].toLowerCase().endsWith('.pdf') ? const Center(child: Text('PDF Browser Link', style: TextStyle(color: Colors.white))) : Image.network(place['attachment']))),
      ),
    );
  }
}