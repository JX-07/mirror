import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Locations extends StatefulWidget {
  const Locations({super.key});

  @override
  State<Locations> createState() => _LocationsState();
}

class _LocationsState extends State<Locations> {

  Future<List<Map<String, dynamic>>> fetchLocations() async {
    final response = await Supabase.instance.client
        .from('locations')
        .select(
      'location_name, description, location_pic, cities(city_name), location_tags(interests(name, image))',
    );
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> fetchTags() async {
    final response = await Supabase.instance.client
        .from('interests')
        .select('name, image');
    return List<Map<String, dynamic>>.from(response);
  }

  final List<String> availableTags = [
    'Adventure',
    'Cultural',
    'Family-friendly',
    'Food & Drinks',
    'Handcrafts',
    'Historical',
    'Nature & Outdoors',
    'Pet-friendly',
    'Relaxation',
    'Romantic',
    'Theme Parks',
  ];
  List<String> dashboardFilterTags = [];
  List<String> newLocationTags = [];

  final _formKey = GlobalKey<FormState>();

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
                                        DropdownButtonFormField<String>(
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black54,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: _focusState.hasFocus
                                                ? ""
                                                : "Select City",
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
                                          onChanged: (val) {},
                                          validator: (value) => value == null
                                              ? "Please select a city"
                                              : null,
                                        ),

                                        const SizedBox(height: 15),

                                        Text("Description"),
                                        TextFormField(
                                          maxLines: 3,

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
                                                  availableTags.map((tag) {
                                                    return CheckedPopupMenuItem<
                                                        String
                                                    >(
                                                      value: tag,
                                                      checked: newLocationTags
                                                          .contains(tag),
                                                      child: Text(tag),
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
                                          // child: DottedBorder(
                                          //   color: Colors.grey[400]!,
                                          //   strokeWidth: 2,
                                          //   dashPattern: const [6, 3], // 6 dash 3 gap
                                          //   borderType: BorderType.RRect,
                                          //   radius: const Radius.circular(15),
                                          //   clipBehavior: Clip.antiAlias,
                                          //   child: Container(
                                          //     width: double.infinity,
                                          //     height: 150,
                                          //     decoration: BoxDecoration(
                                          //       color: Colors.grey[100],
                                          //       borderRadius: BorderRadius.circular(15),
                                          //     ),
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
                                  onPressed: () {
                                    if (_formKey.currentState!.validate()) {
                                      Navigator.pop(context);
                                      print("Form is valid! Saving data...");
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
                      child: const Text("+  Add A New Location"),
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
                    SizedBox(
                      width: 800,
                      child: TextField(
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
                          dashboardFilterTags.contains(value)
                              ? dashboardFilterTags.remove(value)
                              : dashboardFilterTags.add(value);
                        });
                      },
                      itemBuilder: (context) => availableTags.map((tag) {
                        return CheckedPopupMenuItem<String>(
                          value: tag,
                          checked: dashboardFilterTags.contains(tag),
                          child: Text(tag),
                        );
                      }).toList(),
                      child: OutlinedButton.icon(
                        onPressed: null,
                        label: Text(
                          "Tags ${dashboardFilterTags.isNotEmpty ? '(${dashboardFilterTags.length})' : ''}",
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
                    PopupMenuButton<String>(
                      onSelected: (value) {},
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem(
                          value: "Culture",
                          child: Text("Culture"),
                        ),

                        const PopupMenuItem(
                          value: "Nature",
                          child: Text("Nature"),
                        ),

                        const PopupMenuItem(value: "Food", child: Text("Food")),

                        const PopupMenuItem(
                          value: "Shopping",
                          child: Text("Shopping"),
                        ),
                      ],
                      child: OutlinedButton.icon(
                        onPressed: null,
                        label: Text(
                          "City",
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
              future: fetchLocations(),
              builder: (context, snapshot) {
                final locations = snapshot.data ?? [];

                if (locations.isEmpty) {
                  return const Center(
                    child: Text("No locations found in database."),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  itemCount: locations.length,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio:
                    0.3,
                  ),
                  itemBuilder: (context, index) {
                    final location = locations[index];

                    // Data Extraction
                    final String locationName =
                        location["location_name"]?.toString() ?? "Unknown";
                    final String locationDesc =
                        location["description"]?.toString() ?? "";
                    final String cityName =
                        location['cities']?['city_name']?.toString() ??
                            "No City";
                    final String? locationPic = location["location_pic"]
                        ?.toString();

                    final List<Map<String, String>> tagDetails = (location['location_tags'] as List? ?? [])
                        .map((entry) => {
                      "name": entry['interests']['name'].toString(),
                      "image": entry['interests']['image'].toString(),
                    })
                        .toList();

                    return Container(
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
                          // 1. IMAGE SECTION
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(15),
                            ),
                            child: Image.network(
                              locationPic ??
                                  'https://via.placeholder.com/300x200',
                              height: 180,
                              // Slightly reduced to give text more breathing room
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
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

                          // 2. CONTENT SECTION
                          Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  locationName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  cityName,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(
                                      0xff1a4d8c,
                                    ).withOpacity(0.6),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Description',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  locationDesc,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // DYNAMIC TAGS ROW
                                const Text(
                                  'Tags:',
                                  style: TextStyle(
                                    color: Colors.blueGrey,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: tagDetails.take(3).map((name) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: Colors.grey.shade200),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.02),
                                          blurRadius: 2,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.network(
                                          name['image']!,
                                          width: 20, // Small icon size
                                          height: 20,
                                          fit: BoxFit.contain,
                                          errorBuilder: (context, error, stackTrace) =>
                                          const Icon(Icons.category, size: 18),
                                        ),
                                        const SizedBox(width: 8), // Gap between icon and text
                                        // 2. The Tag Name
                                        Text(
                                          name['name']!,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xff1a4d8c), // Your primary blue
                                          ),
                                        ),
                                      ],
                                    ),
                                  )).toList(),
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          Row(
                            children: [
                              // 3. ACTIONS SECTION
                              Padding(
                                padding: EdgeInsetsGeometry.symmetric(
                                  vertical: 20,
                                  horizontal: 10,
                                ),
                                child: Row(
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () {},
                                      label: Text("Edit"),
                                      icon: Icon(Icons.edit),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Color(0xff1a4d8c),
                                        foregroundColor: Colors.white,
                                        minimumSize: Size(200, 20),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Padding(
                                padding: EdgeInsetsGeometry.all(5),
                                child: Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () {},
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        elevation: 0,
                                        side: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                      ),
                                      child: Icon(Icons.delete),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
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
