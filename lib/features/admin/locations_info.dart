import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocationsInfo extends StatefulWidget {
  final Map<String, dynamic> location;
  final VoidCallback onUpdate;

  const LocationsInfo({super.key, required this.location, required this.onUpdate});

  @override
  State<LocationsInfo> createState() => _LocationsInfoState();
}

class _LocationsInfoState extends State<LocationsInfo> {
  Future<void> _updateLocationInfo() async {
    final rawTags = widget.location['location_tags'] as List? ?? [];

    print("DEBUG: Raw tags list: $rawTags");

    if (rawTags.isNotEmpty) {
      print("DEBUG: Keys in first tag object: ${rawTags.first.keys}");
    }

    final idValue = widget.location['id'];

    // Debugging: See what data is actually coming in
    print("DEBUG: Full location data: ${widget.location}");

    final nameController = TextEditingController(
      text: widget.location["location_name"],
    );
    final descController = TextEditingController(
      text: widget.location["description"],
    );
    final imgController = TextEditingController(
      text: widget.location["location_pic"],
    );

    final interestsResponse = await Supabase.instance.client
        .from('interests')
        .select('id, name, image');
    List<Map<String, dynamic>> allInterests = List<Map<String, dynamic>>.from(
      interestsResponse,
    );

    // REPLACE your current mapping logic with this temporarily
    List<int> selectedInterestIds = (widget.location['location_tags'] as List? ?? [])
        .map((e) {
      print("DEBUG: Processing tag object: $e"); // See every key in the object

      final id = e['interest']?['id'] ?? e['interest_id'];
      return id != null ? int.tryParse(id.toString()) : null;
    })
        .whereType<int>()
        .toList();

    print("DEBUG: Selected Tags IDs: $selectedInterestIds");

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Map<String, dynamic> getInterestDetails(int id) =>
              allInterests.firstWhere((i) => i['id'] == id);

          // Common border style
          final inputBorder = OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: Color(0xff1a4d8c),
              width: 1.5,
            ), // Added border color
          );

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: const Text(
              "Edit Location Info",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xff1a4d8c),
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 5),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: "Location Name",
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: inputBorder,
                      enabledBorder: inputBorder,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: "Description",
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: inputBorder,
                      enabledBorder: inputBorder,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imgController,
                    decoration: InputDecoration(
                      labelText: "Image URL",
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: inputBorder,
                      enabledBorder: inputBorder,
                    ),
                  ),

                  const SizedBox(height: 25),
                  const Text(
                    "Tags:",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.blueGrey,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selectedInterestIds.map((id) {
                      final interest = getInterestDetails(id);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.network(
                              interest['image'] ?? '',
                              width: 20,
                              height: 20,
                              errorBuilder: (c, e, s) =>
                                  const Icon(Icons.category, size: 18),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              interest['name'],
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Color(0xff1a4d8c),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => setDialogState(
                                () => selectedInterestIds.remove(id),
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                  const Divider(height: 40),
                  const Text(
                    "Add/Remove Tags:",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.blueGrey,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Updated Toggle UI
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: allInterests.map((interest) {
                      final isSelected = selectedInterestIds.contains(
                        interest['id'],
                      );
                      return OutlinedButton.icon(
                        onPressed: () {
                          setDialogState(() {
                            if (isSelected)
                              selectedInterestIds.remove(interest['id']);
                            else
                              selectedInterestIds.add(interest['id']);
                          });
                        },
                        icon: Icon(
                          isSelected ? Icons.check : Icons.add,
                          size: 16,
                          color: isSelected
                              ? Colors.green
                              : const Color(0xff1a4d8c),
                        ),
                        label: Text(
                          interest['name'],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isSelected
                                ? Colors.green
                                : const Color(0xff1a4d8c),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: isSelected
                              ? Colors.lightGreen.shade50
                              : null,
                          side: BorderSide(
                            color: isSelected
                                ? Colors.green
                                : Colors.grey.shade300,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    await Supabase.instance.client
                        .from('locations')
                        .update({
                          'location_name': nameController.text,
                          'description': descController.text,
                          'location_pic': imgController.text,
                        })
                        .eq('id', idValue);

                    await Supabase.instance.client
                        .from('location_tags')
                        .delete()
                        .eq('location', idValue);
                    final newTags = selectedInterestIds
                        .map(
                          (id) => {'location': idValue, 'interest': id},
                        )
                        .toList();
                    if (newTags.isNotEmpty) {
                      await Supabase.instance.client
                          .from('location_tags')
                          .insert(newTags);
                    }

                    if (!context.mounted) return;

                    Navigator.pop(context);

                    widget.onUpdate();

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Updated successfully!")),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Error updating: $e")),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1a4d8c),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text("Save Changes"),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteLocation() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Location"),
        content: const Text("Are you sure you want to delete this location?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final response = await Supabase.instance.client
            .from('locations')
            .delete()
            .eq('id', widget.location['id'])
            .select();

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Location deleted successfully!")),
          );
        }
      } catch (e) {
        print("Error deleting location: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error deleting location: $e")),
          );
        }
      }
    }
  }

  // Widget _buildRemovableTag(Map<String, String> tag, int interestId) {
  //   return Container(
  //     margin: const EdgeInsets.only(right: 8, bottom: 8),
  //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  //     decoration: BoxDecoration(
  //       color: Colors.blue.shade50,
  //       borderRadius: BorderRadius.circular(20),
  //       border: Border.all(color: Colors.blue.shade100),
  //     ),
  //     child: Row(
  //       mainAxisSize: MainAxisSize.min,
  //       children: [
  //         // 1. Icon
  //         Image.network(tag['image']!, width: 20, height: 20),
  //         const SizedBox(width: 8),
  //
  //         // 2. Name
  //         Text(
  //           tag['name']!,
  //           style: const TextStyle(fontWeight: FontWeight.w500),
  //         ),
  //         const SizedBox(width: 8),
  //
  //         // 3. Delete Button (X)
  //         GestureDetector(
  //           onTap: () => _deleteTagFromSupabase(interestId),
  //           child: const Icon(Icons.close, size: 16, color: Colors.red),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Future<void> _deleteTagFromSupabase(int interestId) async {
    final idValue = widget.location['id'];

    await Supabase.instance.client
        .from('location_tags')
        .delete()
        .eq('location', idValue)
        .eq('interest', interestId);

    // 2. Update the UI locally
    setState(() {
      // Remove the tag from the local list so the UI refreshes
      (widget.location['location_tags'] as List).removeWhere(
        (item) => item['interests']['id'] == interestId,
      );
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Tag removed!")));
  }

  @override
  Widget build(BuildContext context) {
    final locationData = widget.location;
    String locationName = locationData["location_name"] ?? "Unknown Location";
    String cityName =
        locationData['cities']?['city_name']?.toString() ?? "No City";
    String description =
        locationData["description"] ?? "No description available.";
    String imageUrl =
        locationData["location_pic"]?.toString() ??
        'https://via.placeholder.com/400';

    final List<Map<String, String>> tagDetails =
        (locationData['location_tags'] as List? ?? [])
            .map(
              (entry) => {
                "id": entry['interests']['id'].toString(), // 1. Captured the ID
                "name": entry['interests']['name'].toString(),
                "image": entry['interests']['image'].toString(),
              },
            )
            .toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xff1a4d8c)),
      ),
      extendBodyBehindAppBar: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              imageUrl,
              width: double.infinity,
              height: 350,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 300,
                color: Colors.grey[200],
                child: const Icon(
                  Icons.broken_image,
                  size: 50,
                  color: Colors.grey,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locationName,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1a4d8c),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cityName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.blueGrey,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 20),
                  const Text(
                    "About",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      height: 1.5,
                    ),
                  ),

                  SizedBox(height: 20),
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
                    spacing: 8, // Increased spacing for better touch targets
                    runSpacing: 8,
                    children: tagDetails
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey.shade300),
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
                                  tag['image']!,
                                  width: 20,
                                  height: 20,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.category, size: 18),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  tag['name']!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xff1a4d8c),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),

                  SizedBox(height: 30),

                  Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsetsGeometry.symmetric(
                            vertical: 10,
                            horizontal: 5,
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _updateLocationInfo,
                            label: Text("Edit"),
                            icon: Icon(Icons.edit),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xff1a4d8c),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(width: 5),

                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: SizedBox(
                          width: 50,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _deleteLocation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              elevation: 0,
                              // padding: EdgeInsets.zero ensures the icon stays centered
                              padding: EdgeInsets.zero,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: const Icon(Icons.delete),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
