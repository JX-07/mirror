import 'package:flutter/material.dart';
import 'package:kakitravel/core/theme/app_colors.dart';
import 'package:kakitravel/core/theme/app_text_styles.dart';
import 'package:kakitravel/features/admin/cities_info.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class Cities extends StatefulWidget {
  const Cities({super.key});

  @override
  State<Cities> createState() => _CitiesState();
}

class _CitiesState extends State<Cities> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descController = TextEditingController();

  String? selectedState;
  String? _selectedStateFilter;

  final List<String> malaysianStates = [
    'Selangor',
    'Johor',
    'Penang',
    'Perak',
    'Pahang',
    'Negeri Sembilan',
    'Melaka',
    'Kedah',
    'Kelantan',
    'Terengganu',
    'Perlis',
    'Sabah',
    'Sarawak',
    'Kuala Lumpur',
  ];

  final FocusNode _focusCity = FocusNode();
  final FocusNode _focusState = FocusNode();
  final FocusNode _focusDesc = FocusNode();

  List<Map<String, dynamic>> _allCities = [];
  List<Map<String, dynamic>> _filteredCities = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  Future<List<Map<String, dynamic>>> fetchCities() async {
    try {
      print("=== Fetching cities ===");
      final response = await Supabase.instance.client
          .from('cities')
          .select('id, city_name, desc, city_pic, states(state_name)');
      print("=== Fetched ${response.length} cities ===");
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print("=== FETCH ERROR: $e ===");
      rethrow;
    }
  }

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

  Future<void> _addCityInfo() async {
    try {
      print("DEBUG: Fetching bucket list...");
      final buckets = await Supabase.instance.client.storage.listBuckets();
      for (var b in buckets) {
        print("DEBUG: Found bucket: '${b.name}'");
      }
    } catch (e) {
      print("DEBUG: Error listing buckets: $e");
    }

    if (_selectedImage == null) {
      setState(() => _showImageError = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select an image first!"),
          backgroundColor: Colors.red,
        ),
      );
      return; // Stop the function here
    }

    // 2. Show Loading Indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      print("STEP 1: Starting add city");

      final stateResponse = await Supabase.instance.client
          .from('states')
          .select('id')
          .eq('state_name', selectedState!)
          .maybeSingle();
      print("STEP 2: Got state → $stateResponse");

      String? imageUrl;
      if (_selectedImage != null) {
        print("STEP 3: Uploading image...");
        final fileName = 'cities/${DateTime.now().millisecondsSinceEpoch}.png';
        await Supabase.instance.client.storage
            .from('KakiTravel')
            .upload(fileName, _selectedImage!);

        imageUrl = Supabase.instance.client.storage
            .from('KakiTravel')
            .getPublicUrl(fileName);
        print("STEP 4: Image uploaded → $imageUrl");
      } else {
        print("STEP 3: No image selected, skipping upload");
      }

      await Supabase.instance.client.from('cities').insert({
        'city_name': nameController.text,
        'desc': descController.text,
        'city_pic': imageUrl,
        'States': stateResponse?['id'],
      });
      print("STEP 5: City inserted into DB successfully");

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        Navigator.pop(context); // Close "Add City" dialog
        setState(() {
          _citiesFuture = fetchCities();
        }); // Refresh list
      }
    } catch (e, stackTrace) {
      print("CRITICAL ERROR: $e");
      print("STACK TRACE: $stackTrace"); // shows exactly which line crashed
    }
  }

  late Future<List<Map<String, dynamic>>> _citiesFuture;

  @override
  void initState() {
    super.initState();
    _refreshData();
    _citiesFuture = fetchCities();
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    try {
      final response = await fetchCities(); // Your existing fetch function
      setState(() {
        _allCities = response;
        _filteredCities = response; // Initially, show everything
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      // Handle error (e.g., show a snackbar)
    }
  }

  void _runFilter(String enteredKeyword) {
    List<Map<String, dynamic>> results = [];
    if (enteredKeyword.isEmpty) {
      results = _allCities;
    } else {
      results = _allCities
          .where(
            (city) => city["city_name"].toString().toLowerCase().contains(
              enteredKeyword.toLowerCase(),
            ),
          )
          .toList();
    }

    setState(() {
      _filteredCities = results;
    });
  }

  void _applyFilters() {
    String keyword = _searchController.text.toLowerCase();

    setState(() {
      _filteredCities = _allCities.where((city) {
        final nameMatches = city["city_name"].toString().toLowerCase().contains(
          keyword,
        );

        // (If _selectedStateFilter is null or 'All', we skip the state check)
        final stateMatches =
            (_selectedStateFilter == null || _selectedStateFilter == 'All') ||
            (city['states']?['state_name'] == _selectedStateFilter);

        return nameMatches && stateMatches;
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
                      'Cities',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.black),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Manage cities and region',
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
                            return AlertDialog(
                              title: Text("Add New City"),
                              titlePadding: const EdgeInsets.fromLTRB(28, 30, 28, 0),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
                              actionsPadding: const EdgeInsets.fromLTRB(28, 0, 28, 24),

                              content: SizedBox(
                                width: MediaQuery.of(context).size.width * 0.9,
                                child: SingleChildScrollView(
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      spacing: 8,
                                      mainAxisSize: MainAxisSize.max,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                text: "City Name ",
                                                style: Theme.of(context).textTheme.headlineMedium
                                              ),
                                              TextSpan(
                                                text: "*",
                                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                                  color: Theme.of(context).colorScheme.error
                                                )
                                              ),
                                            ],
                                          ),
                                        ),

                                        TextFormField(
                                          controller: nameController,
                                          decoration: InputDecoration(
                                            hintText: _focusCity.hasFocus
                                                ? ""
                                                : "eg. Kuala Lumpur",
                                            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10)
                                          ),
                                          validator: (value) {
                                            if (value == null || value.isEmpty) {
                                              return 'Please enter the city name';
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 8),

                                        Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                  text: "State ",
                                                  style: Theme.of(context).textTheme.headlineMedium
                                              ),
                                              TextSpan(
                                                  text: "*",
                                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                                      color: Theme.of(context).colorScheme.error
                                                  )
                                              ),
                                            ],
                                          ),
                                        ),
                                        DropdownButtonFormField<String>(
                                          style: Theme.of(context).textTheme.bodyLarge,
                                          decoration: InputDecoration(
                                            hintText: _focusState.hasFocus
                                                ? ""
                                                : "Select State",
                                            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                          ),
                                          items: malaysianStates.map((
                                            String state,
                                          ) {
                                            return DropdownMenuItem(
                                              value: state,
                                              child: Text(state),
                                            );
                                          }).toList(),
                                          onChanged: (val) {
                                            setState(() {
                                              selectedState = val;
                                            });
                                          },
                                          validator: (value) => value == null
                                              ? "Please select a state"
                                              : null,
                                        ),

                                        const SizedBox(height: 8),

                                        Text("Description", style: Theme.of(context).textTheme.headlineMedium,),
                                        TextFormField(
                                          controller: descController,
                                          maxLines: 4,

                                          decoration: InputDecoration(
                                            hintText: _focusDesc.hasFocus
                                                ? ""
                                                : "Brief description of the city",
                                            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                          ),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please enter the city description';
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 8),

                                        Text("City Image", style: Theme.of(context).textTheme.headlineMedium,),
                                        GestureDetector(
                                          onTap: _pickImage,
                                          child: Container(
                                            width: double.infinity,
                                            height: 150,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                              border: Border.all(
                                                color: Theme.of(context).colorScheme.outline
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
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.upload_rounded,
                                                  size: 40,
                                                  color: Colors.grey,
                                                ),
                                                const SizedBox(height: 10),
                                                Text(
                                                  "Click to upload or drag and drop",
                                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                    color: Colors.grey,
                                                  )
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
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
                                        onPressed: _addCityInfo,
                                        child: const Text("+  New City"),
                                      ),
                                    ),
                                    SizedBox(width: 16),
                                    OutlinedButton(
                                      onPressed: () => Navigator.pop(context),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20)
                                      ),
                                      child: const Text("Cancel"),
                                    ),
                                  ],
                                ),
                              ],
                              actionsAlignment: MainAxisAlignment.center,
                            );
                          },
                        );
                      },
                      child: const Text("+  New City"),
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
                        onChanged: (value) => _runFilter(value),
                        decoration: InputDecoration(
                          hintText: 'Search city...',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                  ],
                ),

                SizedBox(height: 20),
                Row(
                  children: [
                    // status pup up menu
                    PopupMenuButton<String>(
                      onSelected: (String value) {
                        setState(() {
                          _selectedStateFilter = (value == 'All')
                              ? null
                              : value;
                        });
                        _applyFilters();
                      },
                      itemBuilder: (BuildContext context) {
                        return malaysianStates.map((String state) {
                          return PopupMenuItem<String>(
                            value: state,
                            child: Text(
                              state,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          );
                        }).toList();
                      },
                      child: OutlinedButton.icon(
                        onPressed: null,
                        label: Text(
                          "State",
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
              ],
            ),

            const SizedBox(height: 30),

            if (_isLoading) const Center(child: CircularProgressIndicator()),

            if (!_isLoading && _filteredCities.isEmpty)
              const Center(child: Text("No cities founded.")),

            if (!_isLoading && _filteredCities.isNotEmpty)
              GridView.builder(
                shrinkWrap: true,
                itemCount: _filteredCities.length,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.55,
                ),
                itemBuilder: (context, index) {
                  final city = _filteredCities[index];

                  String city_name = "${city["city_name"]}";
                  String state_name =
                      city['states']?['state_name']?.toString() ?? "No State";
                  String? cityPic = city["city_pic"]?.toString();

                  return Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CitiesInfo(city: city),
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
                              color: Colors.black.withAlpha(10),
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
                                cityPic ?? 'https://via.placeholder.com/150',
                                height: 200,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    height: 200,
                                    width: double.infinity,
                                    color: Colors.grey[200],
                                    child: const Icon(
                                      Icons.broken_image,
                                      color: Colors.grey,
                                    ),
                                  );
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                spacing: 4,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    city_name,
                                    style: Theme.of(context).textTheme.titleMedium,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    state_name,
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
      ),
    );
  }
}
