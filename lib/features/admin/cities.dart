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
          .where((city) =>
          city["city_name"]
              .toString()
              .toLowerCase()
              .contains(enteredKeyword.toLowerCase()))
          .toList();
    }

    setState(() {
      _filteredCities = results;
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
                      'Cities Management',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.black),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Manage cities and region',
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
                              title: Text("Add New City"),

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
                                          "City Name *",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Color(0xff1a4d8c),
                                          ),
                                        ),

                                        TextFormField(
                                          controller: nameController,
                                          decoration: InputDecoration(
                                            hintText: _focusCity.hasFocus
                                                ? ""
                                                : "eg. Kuala Lumpur",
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
                                              return 'Please enter the city name';
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 15),

                                        Text("State"),
                                        DropdownButtonFormField<String>(
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black54,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: _focusState.hasFocus
                                                ? ""
                                                : "Select State",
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

                                        const SizedBox(height: 15),

                                        Text("Description"),
                                        TextFormField(
                                          controller: descController,
                                          maxLines: 4,

                                          decoration: InputDecoration(
                                            hintText: _focusDesc.hasFocus
                                                ? ""
                                                : "Brief description of the city",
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
                                              return 'Please enter the city description';
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 15),

                                        Text("City Image"),
                                        GestureDetector(
                                          onTap: _pickImage,
                                          child: Container(
                                            width: double.infinity,
                                            height: 150,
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
                                  onPressed: _addCityInfo,
                                  child: const Text("+  Add A New City"),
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
                      child: const Text("+  Add A New City"),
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
                    // status pup up menu
                    PopupMenuButton<String>(
                      onSelected: (String value) {
                        print("Selected State: $value");
                      },
                      itemBuilder: (BuildContext context) {
                        return malaysianStates.map((String state) {
                          return PopupMenuItem<String>(
                            value: state,
                            child: Text(
                              state,
                              style: const TextStyle(fontSize: 14),
                            ),
                          );
                        }).toList();
                      },
                      child: OutlinedButton.icon(
                        onPressed: null,
                        label: Text(
                          "State",
                          style: TextStyle(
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
              ],
            ),

            const SizedBox(height: 30),

            FutureBuilder<List<Map<String, dynamic>>>(
              future: _citiesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // 2. Handle Error State (This is likely why it looks blank!)
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text(
                        "Error: ${snapshot.error}",
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  );
                }

                final cities = snapshot.data ?? [];

                if (cities.isEmpty) {
                  return const Center(
                    child: Text("No cities found in database."),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  itemCount: cities.length,
                  physics: NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 0.70,
                  ),

                  // --- size based on the device size
                  // gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  //   maxCrossAxisExtent: 200.0,
                  //   crossAxisSpacing: 15,
                  //   mainAxisSpacing: 15,
                  //   childAspectRatio: 0.65,
                  // ),
                  itemBuilder: (context, index) {
                    final city = cities[index];

                    String city_name = "${city["city_name"]}";
                    String city_desc = "${city["desc"]}";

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
                                padding: EdgeInsetsGeometry.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      city_name,
                                      style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    Text(
                                      state_name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(
                                          0xff1a4d8c,
                                        ).withValues(alpha: 0.5),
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
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
