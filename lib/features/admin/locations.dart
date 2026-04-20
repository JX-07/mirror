import 'dart:io';

import 'package:flutter/material.dart';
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
  bool _isUploading = false;

  @override
  void dispose() {
    // Remove _animationController?.dispose(); // DELETE THIS LINE
    _nameController.dispose();
    _descController.dispose();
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
          'id, location_name, description, location_pic, cities(id, city_name), location_tags(interests(name, image))',
        );
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> fetchTags() async {
    final response = await Supabase.instance.client
        .from('interests')
        .select('name, image');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> _addLocationInfo() async {
    // 1. Validation
    if (_addLocationCityId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Select a city")));
      return;
    }

    // 2. Show Loading Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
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
      print("STEP 7: All tags linked successfully");

      // 6. Success Execution
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _loadData();

          // 1. Close the Loading Dialog (The top-most overlay)
          if (Navigator.canPop(context)) {
            Navigator.of(context, rootNavigator: true).pop();
          }

          // 2. Close the "Add Location" Dialog
          // We check canPop again to ensure we are closing the dialog, not the screen
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Location added successfully!")),
          );
        });
      }
    } catch (e) {
      print("CRITICAL ERROR: $e");

      // 7. Handle Error Safely
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // Only try to pop the loading dialog if it's actually there
          if (Navigator.canPop(context)) {
            Navigator.of(context, rootNavigator: true).pop();
          }

          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error: $e")));
        });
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
                      'Locations Management',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.black),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Manage locations',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.black54,
                        fontSize: 15,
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
                            return AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              title: Text("Add New Location"),

                              content: SizedBox(
                                width: MediaQuery.of(context).size.width * 0.4,

                                // height: MediaQuery.of(context).size.width * 0.3,
                                child: SingleChildScrollView(
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Location Name *",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Color(0xff1a4d8c),
                                          ),
                                        ),

                                        TextFormField(
                                          controller: _nameController,
                                          decoration: InputDecoration(
                                            hintText: _focusCity.hasFocus
                                                ? ""
                                                : "eg. ESCAPE Penang",
                                            filled: true,
                                            fillColor: Colors.grey[200],
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              borderSide: BorderSide(
                                                color: Colors.grey,
                                                width: 1,
                                              ),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 12,
                                                ),
                                          ),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please enter the location name';
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 15),

                                        Text("City"),
                                        DropdownButtonFormField<int>(
                                          initialValue:
                                              _availableCities.any(
                                                (city) =>
                                                    city['id'] ==
                                                    _addLocationCityId,
                                              )
                                              ? _addLocationCityId
                                              : null,
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black54,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: "Select City",
                                            filled: true,
                                            fillColor: Colors.grey[200],
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              borderSide: BorderSide(
                                                color: Colors.grey,
                                                width: 1,
                                              ),
                                            ),
                                          ),
                                          // 2. Map from your dynamic list
                                          items: _availableCities.map((city) {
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
                                          validator: (value) => value == null
                                              ? "Please select a city"
                                              : null,
                                        ),

                                        const SizedBox(height: 15),

                                        Text("Description"),
                                        TextFormField(
                                          maxLines: 3,
                                          controller: _descController,
                                          decoration: InputDecoration(
                                            hintText: _focusDesc.hasFocus
                                                ? ""
                                                : "Brief description of the location",
                                            filled: true,
                                            fillColor: Colors.grey[200],
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              borderSide: BorderSide(
                                                color: Colors.grey,
                                                width: 1,
                                              ),
                                            ),
                                          ),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please enter the location description';
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 15),

                                        Text(
                                          "Tags *",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xff1a4d8c),
                                          ),
                                        ),

                                        SizedBox(height: 3),

                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          children: [
                                            PopupMenuButton<String>(
                                              onSelected: (String tag) {
                                                setState(() {
                                                  if (newLocationTags.contains(
                                                    tag,
                                                  )) {
                                                    newLocationTags.remove(tag);
                                                  } else {
                                                    newLocationTags.add(tag);
                                                  }
                                                });
                                              },
                                              itemBuilder: (context) =>
                                                  _availableTagsFromDB.map((
                                                    tagMap,
                                                  ) {
                                                    final tagName =
                                                        tagMap['name']
                                                            as String;
                                                    return CheckedPopupMenuItem<
                                                      String
                                                    >(
                                                      value: tagName,
                                                      checked: newLocationTags
                                                          .contains(tagName),
                                                      child: Text(tagName),
                                                    );
                                                  }).toList(),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 8,
                                                    ),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xff1a4d8c,
                                                    ),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.add,
                                                      size: 18,
                                                      color: Color(0xff1a4d8c),
                                                    ),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      "Add Tags",
                                                      style: TextStyle(
                                                        color: Color(
                                                          0xff1a4d8c,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            ...newLocationTags.map(
                                              (tag) => Chip(
                                                label: Text(
                                                  tag,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                backgroundColor:
                                                    Colors.grey[200],
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                onDeleted: () {
                                                  setState(() {
                                                    newLocationTags.remove(tag);
                                                  });
                                                },
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 15),

                                        Text("Location Image"),
                                        GestureDetector(
                                          onTap: _pickImage,
                                          child: Container(
                                            width: double.infinity,
                                            height: 120,
                                            decoration: BoxDecoration(
                                              color: Colors.grey[100],
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                              border: Border.all(
                                                color: Colors.grey[400]!,
                                                width: 1.5,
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
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.cloud_upload_outlined,
                                                  size: 40,
                                                  color: Colors.grey[600],
                                                ),
                                                const SizedBox(height: 10),
                                                Text(
                                                  "Click to upload or drag and drop",
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                    fontWeight: FontWeight.w500,
                                                  ),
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
                                ElevatedButton(
                                  onPressed: () async {
                                    if (_formKey.currentState!.validate()) {
                                      await _addLocationInfo();
                                    }
                                  },
                                  child: const Text("+  Add A New Location"),
                                ),

                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xff1a4d8c),

                                    side: const BorderSide(
                                      color: Color(0xff1a4d8c),
                                      width: 1,
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 20,
                                    ),
                                  ),
                                  child: const Text("Cancel"),
                                ),
                              ],
                            );
                          },
                        );
                      },

                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(20, 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text("+ Add New Location"),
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

                SizedBox(height: 10),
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
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.white,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F7D5A),
                          foregroundColor: Color(0xfff2f3f4),

                          minimumSize: Size(20, 10),
                          side: const BorderSide(color: Colors.transparent),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(13),
                          ),
                        ),
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: Color(0xfff2f3f4),
                        ),
                      ),
                    ),

                    SizedBox(width: 15),
                    // location pup up menu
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
                          // Now dynamic!
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.white,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F7D5A),
                          foregroundColor: Color(0xfff2f3f4),

                          minimumSize: Size(20, 10),
                          side: const BorderSide(color: Colors.transparent),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(13),
                          ),
                        ),
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: Color(0xfff2f3f4),
                        ),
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
                          childAspectRatio: 0.70,
                        ),
                    itemBuilder: (context, index) {
                      final location = _filteredLocations[index];

                      // Data Extraction
                      final String locationName =
                          location["location_name"]?.toString() ?? "Unknown";
                      final String cityName =
                          location['cities']?['city_name']?.toString() ??
                          "No City";
                      final String? locationPic = location["location_pic"]
                          ?.toString();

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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        locationName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 25,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        cityName,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(
                                            0xff1a4d8c,
                                          ).withOpacity(0.6),
                                        ),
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
