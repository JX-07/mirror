import 'package:flutter/material.dart';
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

  Future<List<Map<String, dynamic>>> fetchCities() async {
    final response = await Supabase.instance.client
        .from('cities')
        .select('city_name, desc, city_pic, states(state_name)');
    return List<Map<String, dynamic>>.from(response);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: Column(
          spacing: 24,
          // header
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    Text(
                      'Cities Management',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.black
                      ),
                    ),
                    Text(
                      'Manage cities and region',
                      style: Theme.of(context).textTheme.headlineMedium,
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
                                              borderRadius: BorderRadius.circular(20),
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
                                              borderRadius: BorderRadius.circular(20),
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
                                              ? "Please select a state"
                                              : null,
                                        ),

                                        const SizedBox(height: 15),

                                        Text("Description"),
                                        TextFormField(
                                          maxLines: 4,

                                          decoration: InputDecoration(
                                            hintText: _focusDesc.hasFocus
                                                ? ""
                                                : "Brief description of the city",
                                            filled: true,
                                            fillColor: Colors.grey[200],
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(20),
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
                                                  ? DecorationImage(image: FileImage(_selectedImage!), fit: BoxFit.cover)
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
                    ),
                  ],
                ),
              ],
            ),
            //search and filter
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Theme.of(context).colorScheme.onPrimary,
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withAlpha(40),
                    blurRadius: 2,
                    offset: const Offset(1, 2),
                  )
                ],
              ),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              child: Column(
                spacing: 16,
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search city...',
                      prefixIcon: Icon(Icons.search),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                      isDense: true,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outline, 
                        ),
                      )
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
                      itemBuilder: (BuildContext context){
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
                        ],
                        child: OutlinedButton.icon(
                          iconAlignment: IconAlignment.end,
                          onPressed: null,
                          label: Text(
                            "State",
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.secondary,
                              side: const BorderSide(color: Colors.transparent),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadiusGeometry.circular(16),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 14, horizontal: 20)
                          ),
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

            ),

            FutureBuilder<List<Map<String, dynamic>>>(
              future: fetchCities(),
              builder: (context, snapshot) {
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
                    crossAxisCount: 4,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 0.65,
                  ),
                  itemBuilder: (context, index) {
                    final city = cities[index];

                    String cityName = "${city["city_name"]}";
                    String cityDesc = "${city["desc"]}";

                    String stateName = city['states']?['state_name']?.toString() ?? "No State";

                    String? cityPic = city["city_pic"]?.toString();

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Theme.of(context).colorScheme.outline.withAlpha(40)),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.outline.withAlpha(40),
                            blurRadius: 2,
                            offset: const Offset(1, 2),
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
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 180,
                                  width: double.infinity,
                                  color: Theme.of(context).colorScheme.outline.withAlpha(40),
                                  child: const Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            ),
                          ),

                          Expanded(
                            child: Padding(
                              padding: EdgeInsetsGeometry.symmetric(vertical: 12.0, horizontal: 16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 6,
                                children: [
                                  Text(
                                    cityName,
                                    style: Theme.of(context).textTheme.titleMedium
                                  ),

                                  Text(
                                    stateName,
                                    style: Theme.of(context).textTheme.headlineMedium,
                                  ),

                                  Text(
                                    cityDesc,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.black54,
                                    ),
                                  ),

                          Row(
                            children: [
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
                                    ],
                                  ),

                                  const Spacer(), // Spacer to push the buttons to the bottom

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    spacing: 10,
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () {},
                                          label: Text("Edit"),
                                          icon: Icon(Icons.edit)
                                        ),
                                      ),
                                      OutlinedButton(
                                        onPressed: () {},
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                        child: Icon(Icons.delete),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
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
