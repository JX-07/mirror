import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'locations_info.dart';

class Locations extends StatefulWidget {
  const Locations({super.key});

  @override
  State<Locations> createState() => _LocationsState();
}

class _LocationsState extends State<Locations> {
  List<Map<String, dynamic>> _allLocations = []; // Master list
  List<Map<String, dynamic>> _filteredLocations = []; // List shown on screen
  final TextEditingController _searchController = TextEditingController();

  List<String> _dashboardFilterTags = []; // Your current tags selection
  bool _isLoading = true;
  bool _isTagsLoading = true;

  List<Map<String, dynamic>> _availableTagsFromDB = [];
  List<String> dashboardFilterTags = [];
  List<String> newLocationTags = [];

  List<Map<String, dynamic>> _availableCities = [];
  List<int> _selectedCityIds = []; // Stores the ID of the selected city
  bool _isCitiesLoading = true;
  int? _addLocationCityId = null;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _openTimeController = TextEditingController();
  final TextEditingController _closedTimeController = TextEditingController();
  final TextEditingController _priceRangeController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _longController = TextEditingController();
  bool _isUploading = false;

  @override
  void dispose() {
    // Remove _animationController?.dispose(); // DELETE THIS LINE
    _nameController.dispose();
    _descController.dispose();
    _addressController.dispose();
    _openTimeController.dispose();
    _closedTimeController.dispose();
    _priceRangeController.dispose();
    _latController.dispose();
    _longController.dispose();
    _searchController.dispose(); // Add this
    _focusCity.dispose();
    _focusState.dispose();
    _focusDesc.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> fetchLocations() async {
    final response = await Supabase.instance.client
        .from('locations')
        .select(
      'id, location_name, description, location_pic, address, open_time, closed_time, price_range, coordinates, cities(id, city_name), location_tags(interests(id, name, image))',
    );
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> fetchTags() async {
    final response = await Supabase.instance.client
        .from('interests')
        .select('name, image');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> _addLocationInfo(BuildContext dialogContext) async {
    // 1. Validation
    if (_addLocationCityId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Select a city")));
      return;
    }

    // 2. Show Loading Dialog
    showDialog(
      context: dialogContext,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      print("STEP 1: Starting to add location");

      // 3. Upload Image (If selected)
      String? imageUrl;
      if (_selectedImage != null) {
        print("STEP 2: Uploading image...");
        final fileName =
            'locations/${DateTime.now().millisecondsSinceEpoch}.png';
        await Supabase.instance.client.storage
            .from('KakiTravel') // Ensure this bucket exists
            .upload(fileName, _selectedImage!);

        imageUrl = Supabase.instance.client.storage
            .from('KakiTravel')
            .getPublicUrl(fileName);
        print("STEP 3: Image uploaded → $imageUrl");
      }

      // 4. Insert Location
      print("STEP 4: Inserting location into DB...");
      final newLocation = await Supabase.instance.client
          .from('locations')
          .insert({
        'location_name': _nameController.text,
        'description': _descController.text,
        'location_pic': imageUrl, // Using the uploaded image URL
        'City': _addLocationCityId,
        'address': _addressController.text,
        'open_time': _openTimeController.text.isNotEmpty ? _openTimeController.text : null,
        'closed_time': _closedTimeController.text.isNotEmpty ? _closedTimeController.text : null,
        'price_range': _priceRangeController.text,
        'coordinates': (_latController.text.isNotEmpty && _longController.text.isNotEmpty)
            ? [double.parse(_longController.text), double.parse(_latController.text)]
            : null,
      })
          .select('id')
          .single();

      final int locationId = newLocation['id'];
      print("STEP 5: Location inserted with ID: $locationId");

      // 5. Loop through and link tags
      print("STEP 6: Inserting tags...");
      for (String tagName in newLocationTags) {
        final interest = await Supabase.instance.client
            .from('interests')
            .select('id')
            .eq('name', tagName)
            .single();

        // Using the exact column names: 'location' and 'interest'
        await Supabase.instance.client.from('location_tags').insert({
          'location': locationId,
          'interest': interest['id'],
        });
      }

      // 6. Success Execution
      if (mounted) {
        _loadData();
        dialogContext.pop();
        dialogContext.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location added successfully!")),
        );
      }
    } catch (e) {
      print("CRITICAL ERROR: $e");

      // 7. Handle Error Safely
      if (mounted) {
        dialogContext.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  final _formKey = GlobalKey<FormState>();

  final FocusNode _focusCity = FocusNode();
  final FocusNode _focusState = FocusNode();
  final FocusNode _focusDesc = FocusNode();

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _showImageError = false;

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _showImageError = false; // Reset error if you have one
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _fetchAvailableTags();
    _fetchAvailableCities();
  }

  Future<void> _loadData() async {
    final data = await fetchLocations();

    if (!mounted) {
      return;
    }

    setState(() {
      _allLocations = data;
      _filteredLocations = data;
      _isLoading = false;
    });
  }

  Future<void> _fetchAvailableTags() async {
    try {
      final response = await Supabase.instance.client
          .from('interests')
          .select('name');

      setState(() {
        _availableTagsFromDB = List<Map<String, dynamic>>.from(response);
        _isTagsLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching interests: $e");
      setState(() => _isTagsLoading = false);
    }
  }

  Future<void> _fetchAvailableCities() async {
    try {
      final response = await Supabase.instance.client
          .from('cities')
          .select('id, city_name');
      setState(() {
        _availableCities = List<Map<String, dynamic>>.from(response);
        _isCitiesLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching cities: $e");
    }
  }

  void _applyFilters() {
    String keyword = _searchController.text.toLowerCase();

    setState(() {
      _filteredLocations = _allLocations.where((loc) {
        final nameMatches = loc["location_name"]
            .toString()
            .toLowerCase()
            .contains(keyword);

        // Tag Filter
        final tagMatches =
            _dashboardFilterTags.isEmpty ||
                (loc['location_tags'] as List).any(
                      (t) => _dashboardFilterTags.contains(t['interests']?['name']),
                );

        // City Filter (Now works because _selectedCityIds is a List<int>)
        final cityMatches =
            _selectedCityIds.isEmpty ||
                _selectedCityIds.contains(loc['cities']?['id']);

        return nameMatches && tagMatches && cityMatches;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 20.0),
        child: Column(
          // header
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Locations',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.black),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Manage locations',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),

                Column(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return StatefulBuilder(
                              builder: (context, setDialogState) {
                                return AlertDialog(
                                  title: Text("Add New Location"),
                                  titlePadding: const EdgeInsets.fromLTRB(28, 30, 28, 0),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
                                  actionsPadding: const EdgeInsets.fromLTRB(28, 0, 28, 24),

                                  content: SizedBox(
                                    width: MediaQuery
                                        .of(context)
                                        .size
                                        .width * 0.9,
                                    child: SingleChildScrollView(
                                      child: Form(
                                        key: _formKey,
                                        child: Column(
                                          spacing: 8,
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text.rich(
                                              TextSpan(
                                                children: [
                                                  TextSpan(
                                                      text: "Location Name ",
                                                      style: Theme
                                                          .of(context)
                                                          .textTheme
                                                          .headlineMedium
                                                  ),
                                                  TextSpan(
                                                      text: "*",
                                                      style: Theme
                                                          .of(context)
                                                          .textTheme
                                                          .headlineMedium
                                                          ?.copyWith(
                                                          color: Theme
                                                              .of(context)
                                                              .colorScheme
                                                              .error
                                                      )
                                                  ),
                                                ],
                                              ),
                                            ),

                                            TextFormField(
                                              controller: _nameController,
                                              decoration: InputDecoration(
                                                  hintText: _focusCity.hasFocus
                                                      ? ""
                                                      : "eg. ESCAPE Penang",
                                                  contentPadding: const EdgeInsets
                                                      .symmetric(vertical: 10,
                                                      horizontal: 10)
                                              ),
                                              validator: (value) {
                                                if (value == null ||
                                                    value.isEmpty) {
                                                  return 'Please enter the location name';
                                                }
                                                return null;
                                              },
                                            ),

                                            const SizedBox(height: 8),

                                            Text.rich(
                                              TextSpan(
                                                children: [
                                                  TextSpan(
                                                      text: "City ",
                                                      style: Theme
                                                          .of(context)
                                                          .textTheme
                                                          .headlineMedium
                                                  ),
                                                  TextSpan(
                                                      text: "*",
                                                      style: Theme
                                                          .of(context)
                                                          .textTheme
                                                          .headlineMedium
                                                          ?.copyWith(
                                                          color: Theme
                                                              .of(context)
                                                              .colorScheme
                                                              .error
                                                      )
                                                  ),
                                                ],
                                              ),
                                            ),
                                            DropdownButtonFormField<int>(
                                              initialValue:
                                              _availableCities.any(
                                                    (city) =>
                                                city['id'] ==
                                                    _addLocationCityId,
                                              )
                                                  ? _addLocationCityId
                                                  : null,
                                              style: Theme
                                                  .of(context)
                                                  .textTheme
                                                  .bodyLarge,
                                              decoration: InputDecoration(
                                                hintText: "Select City",
                                                contentPadding: const EdgeInsets
                                                    .symmetric(vertical: 10,
                                                    horizontal: 10),
                                              ),
                                              // 2. Map from your dynamic list
                                              items: _availableCities.map((
                                                  city) {
                                                return DropdownMenuItem<int>(
                                                  value: city['id'],
                                                  // Use ID as the value
                                                  child: Text(
                                                    city['city_name'],
                                                  ), // Show the name to user
                                                );
                                              }).toList(),
                                              onChanged: (val) {
                                                setState(() {
                                                  _addLocationCityId = val;
                                                });
                                              },
                                              validator: (value) =>
                                              value == null
                                                  ? "Please select a city"
                                                  : null,
                                            ),

                                            const SizedBox(height: 8),

                                            Text("Description", style: Theme
                                                .of(context)
                                                .textTheme
                                                .headlineMedium),
                                            TextFormField(
                                              maxLines: 3,
                                              controller: _descController,
                                              decoration: InputDecoration(
                                                hintText: _focusDesc.hasFocus
                                                    ? ""
                                                    : "Brief description of the location",
                                                contentPadding: const EdgeInsets
                                                    .symmetric(vertical: 10,
                                                    horizontal: 10),
                                              ),
                                              validator: (value) {
                                                if (value == null ||
                                                    value.isEmpty) {
                                                  return 'Please enter the location description';
                                                }
                                                return null;
                                              },
                                            ),

                                            const SizedBox(height: 8),

                                            Text("Address", style: Theme.of(context).textTheme.headlineMedium),
                                            TextFormField(
                                              controller: _addressController,
                                              decoration: InputDecoration(
                                                hintText: "eg. Jalan Teluk Bahang, 11050, Penang",
                                                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                              ),
                                            ),

                                            const SizedBox(height: 8),

                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text("Open Time", style: Theme.of(context).textTheme.headlineMedium),
                                                      TextFormField(
                                                        controller: _openTimeController,
                                                        readOnly: true,
                                                        decoration: InputDecoration(
                                                          hintText: "00:00:00",
                                                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                                        ),
                                                        onTap: () async {
                                                          TimeOfDay? pickedTime = await showTimePicker(
                                                            context: context,
                                                            initialTime: TimeOfDay.now(),
                                                          );
                                                          if (pickedTime != null) {
                                                            setDialogState(() {
                                                              _openTimeController.text = "${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}:00";
                                                            });
                                                          }
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text("Closed Time", style: Theme.of(context).textTheme.headlineMedium),
                                                      TextFormField(
                                                        controller: _closedTimeController,
                                                        readOnly: true,
                                                        decoration: InputDecoration(
                                                          hintText: "00:00:00",
                                                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                                        ),
                                                        onTap: () async {
                                                          TimeOfDay? pickedTime = await showTimePicker(
                                                            context: context,
                                                            initialTime: TimeOfDay.now(),
                                                          );
                                                          if (pickedTime != null) {
                                                            setDialogState(() {
                                                              _closedTimeController.text = "${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}:00";
                                                            });
                                                          }
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 8),

                                            Text("Price Range", style: Theme.of(context).textTheme.headlineMedium),
                                            TextFormField(
                                              controller: _priceRangeController,
                                              decoration: InputDecoration(
                                                hintText: "eg. RM10 - RM50",
                                                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                              ),
                                            ),

                                            const SizedBox(height: 8),

                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text("Latitude", style: Theme.of(context).textTheme.headlineMedium),
                                                      TextFormField(
                                                        controller: _latController,
                                                        keyboardType: TextInputType.number,
                                                        decoration: InputDecoration(
                                                          hintText: "e.g. 5.4491",
                                                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text("Longitude", style: Theme.of(context).textTheme.headlineMedium),
                                                      TextFormField(
                                                        controller: _longController,
                                                        keyboardType: TextInputType.number,
                                                        decoration: InputDecoration(
                                                          hintText: "e.g. 100.2151",
                                                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 8),

                                            Text.rich(
                                              TextSpan(
                                                children: [
                                                  TextSpan(
                                                      text: "Tags ",
                                                      style: Theme
                                                          .of(context)
                                                          .textTheme
                                                          .headlineMedium
                                                  ),
                                                  TextSpan(
                                                      text: "*",
                                                      style: Theme
                                                          .of(context)
                                                          .textTheme
                                                          .headlineMedium
                                                          ?.copyWith(
                                                          color: Theme
                                                              .of(context)
                                                              .colorScheme
                                                              .error
                                                      )
                                                  ),
                                                ],
                                              ),
                                            ),

                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              children: [
                                                PopupMenuButton<String>(
                                                  onSelected: (String tag) {
                                                    setDialogState(() {
                                                      if (newLocationTags.contains(tag)) {
                                                        newLocationTags.remove(tag);
                                                      } else {
                                                        newLocationTags.add(tag);
                                                      }
                                                    });
                                                  },
                                                  itemBuilder: (context) =>
                                                      _availableTagsFromDB.map((
                                                          tagMap,) {
                                                        final tagName =
                                                        tagMap['name']
                                                        as String;
                                                        return CheckedPopupMenuItem<
                                                            String
                                                        >(
                                                          value: tagName,
                                                          checked: newLocationTags
                                                              .contains(
                                                              tagName),
                                                          child: Text(tagName),
                                                        );
                                                      }).toList(),
                                                  child: Container(
                                                    padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 8,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                      BorderRadius.circular(10),
                                                      border: Border.all(
                                                        color: Theme
                                                            .of(context)
                                                            .colorScheme
                                                            .outline,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                      MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.add,
                                                          size: 18,
                                                          color: Theme
                                                              .of(context)
                                                              .colorScheme
                                                              .primary,
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          "Add Tags",
                                                          style: Theme
                                                              .of(context)
                                                              .textTheme
                                                              .bodyMedium,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),

                                                ...newLocationTags.map(
                                                      (tag) =>
                                                      Chip(
                                                        label: Text(
                                                          tag,
                                                          style: Theme
                                                              .of(context)
                                                              .textTheme
                                                              .bodyMedium,
                                                        ),
                                                        side: BorderSide(
                                                          color: Theme.of(context).colorScheme.outline,
                                                          width: 1.0,
                                                        ),
                                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius: BorderRadius.circular(10),
                                                        ),
                                                        padding: const EdgeInsets
                                                            .symmetric(
                                                          horizontal: 8,
                                                          vertical: 8,
                                                        ),
                                                        onDeleted: () {
                                                          setDialogState(() {
                                                            newLocationTags.remove(tag);
                                                          });
                                                        },
                                                      ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 8),

                                            Text("Location Image", style: Theme
                                                .of(context)
                                                .textTheme
                                                .headlineMedium),
                                            GestureDetector(
                                              onTap: () async {
                                                await _pickImage();
                                                setDialogState(() {});
                                              },
                                              child: Container(
                                                width: double.infinity,
                                                height: 150,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                  BorderRadius.circular(15),
                                                  border: Border.all(
                                                      color: Theme
                                                          .of(context)
                                                          .colorScheme
                                                          .outline
                                                  ),
                                                  image: _selectedImage != null
                                                      ? DecorationImage(
                                                    image: FileImage(
                                                      _selectedImage!,
                                                    ),
                                                    fit: BoxFit.cover,
                                                  )
                                                      : null,
                                                ),
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment
                                                      .center,
                                                  children: [
                                                    Icon(
                                                      Icons.upload_rounded,
                                                      size: 40,
                                                      color: Colors.grey,
                                                    ),
                                                    const SizedBox(height: 10),
                                                    Text(
                                                        "Click to upload or drag and drop",
                                                        style: Theme
                                                            .of(context)
                                                            .textTheme
                                                            .bodyLarge
                                                            ?.copyWith(
                                                          color: Colors.grey,
                                                        )
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            // ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  actions: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () async {
                                              if (_formKey.currentState!
                                                  .validate()) {
                                                await _addLocationInfo(context);
                                              }
                                            },
                                            child: const Text(
                                                "+  New Location"),
                                          ),
                                        ),
                                        SizedBox(width: 16),
                                        OutlinedButton(
                                          onPressed: () => context.pop(),
                                          style: OutlinedButton.styleFrom(
                                              padding: const EdgeInsets
                                                  .symmetric(
                                                  horizontal: 26, vertical: 20)
                                          ),
                                          child: const Text("Cancel"),
                                        ),
                                      ],
                                    ),
                                  ],
                                  actionsAlignment: MainAxisAlignment.center,
                                );
                              }
                            );
                          },
                        );
                      },
                      child: const Text("+  New Location"),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 30),

            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) => _applyFilters(),
                        decoration: InputDecoration(
                          hintText: 'Search location...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                  ],
                ),

                SizedBox(height: 20),
                // tags popup menu
                Row(
                  children: [
                    PopupMenuButton<String>(
                      offset: const Offset(0, 65),
                      onSelected: (String value) {
                        setState(() {
                          if (_dashboardFilterTags.contains(value)) {
                            _dashboardFilterTags.remove(value);
                          } else {
                            _dashboardFilterTags.add(value);
                          }
                        });
                        _applyFilters();
                      },
                      itemBuilder: (context) =>
                          _availableTagsFromDB.map((tagMap) {
                            final tagName = tagMap['name'] as String;
                            return CheckedPopupMenuItem<String>(
                              value: tagName,
                              checked: _dashboardFilterTags.contains(tagName),
                              child: Text(tagName),
                            );
                          }).toList(),
                      child: OutlinedButton.icon(
                        onPressed: null,
                        label: Text(
                          _dashboardFilterTags.isEmpty
                              ? "Tags"
                              : "Tags (${_dashboardFilterTags.length})",
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.secondary,
                          padding: EdgeInsets.symmetric(horizontal: 34, vertical: 14),
                          side: const BorderSide(color: Colors.transparent),
                        ),
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                        iconAlignment: IconAlignment.end,
                      ),
                    ),

                    SizedBox(width: 20),
                    // location pop up menu
                    PopupMenuButton<int>(
                      offset: const Offset(0, 65),
                      onSelected: (int cityId) {
                        setState(() {
                          if (_selectedCityIds.contains(cityId)) {
                            _selectedCityIds.remove(cityId);
                          } else {
                            _selectedCityIds.add(cityId);
                          }
                        });
                        _applyFilters();
                      },
                      itemBuilder: (context) => _availableCities.map((city) {
                        return CheckedPopupMenuItem<int>(
                          value: city['id'],
                          checked: _selectedCityIds.contains(city['id']),
                          child: Text(city['city_name']),
                        );
                      }).toList(),
                      child: OutlinedButton.icon(
                        onPressed: null,
                        label: Text(
                          _selectedCityIds.isEmpty
                              ? "City"
                              : "City (${_selectedCityIds.length})",
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.secondary,
                          padding: EdgeInsets.symmetric(horizontal: 34, vertical: 14),
                          side: const BorderSide(color: Colors.transparent),
                        ),
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                        iconAlignment: IconAlignment.end,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                if (_isLoading)
                  const Center(child: CircularProgressIndicator()),

                if (!_isLoading && _filteredLocations.isEmpty)
                  const Center(child: Text("No locations found in database.")),

                if (!_isLoading && _filteredLocations.isNotEmpty)
                  GridView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredLocations.length,
                    // Use the filtered list
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                      childAspectRatio: 0.55,
                    ),
                    itemBuilder: (context, index) {
                      final location = _filteredLocations[index];

                      // Data Extraction
                      final String locationName =
                          location["location_name"]?.toString().trim() ?? "Unknown";
                      final String cityName =
                          location['cities']?['city_name']?.toString().trim() ??
                              "No City";
                      final String? locationPic = location["location_pic"]
                          ?.toString().trim();

                      return Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LocationsInfo(
                                  location: location,
                                  onUpdate: () =>
                                      _loadData(), // Refresh the list after editing
                                ),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(15),
                                  ),
                                  child: Image.network(
                                    locationPic ??
                                        'https://via.placeholder.com/300x200',
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                        Container(
                                          height: 180,
                                          width: double.infinity,
                                          color: Colors.grey[200],
                                          child: const Icon(
                                            Icons.broken_image,
                                            color: Colors.grey,
                                          ),
                                        ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    spacing: 4,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        locationName,
                                        style: Theme.of(context).textTheme.titleMedium,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        cityName,
                                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                            color: Theme.of(context).colorScheme.primary.withAlpha(120)
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}