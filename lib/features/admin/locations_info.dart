import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocationsInfo extends StatefulWidget {
  final Map<String, dynamic> location;
  final VoidCallback onUpdate;

  const LocationsInfo({super.key, required this.location, required this.onUpdate});

  @override
  State<LocationsInfo> createState() => _LocationsInfoState();
}

class _LocationsInfoState extends State<LocationsInfo> {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(StateSetter setDialogState) async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setDialogState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  String _getStoragePath(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final index = segments.indexWhere((s) => s.toLowerCase() == 'kakitravel');
      return index != -1 ? segments.sublist(index + 1).join('/') : '';
    } catch (_) {
      return '';
    }
  }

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
    final addressController = TextEditingController(
      text: widget.location["address"] ?? "",
    );
    final openTimeController = TextEditingController(
      text: widget.location["open_time"] ?? "",
    );
    final closedTimeController = TextEditingController(
      text: widget.location["closed_time"] ?? "",
    );
    final priceRangeController = TextEditingController(
      text: widget.location["price_range"] ?? "",
    );

    final coords = widget.location['coordinates'] as List?;
    final latController = TextEditingController(
      text: coords != null && coords.length >= 2 ? coords[1].toString() : "",
    );
    final longController = TextEditingController(
      text: coords != null && coords.length >= 2 ? coords[0].toString() : "",
    );

    _selectedImage = null; // Reset for this edit session

    final interestsResponse = await Supabase.instance.client
        .from('interests')
        .select('id, name, image');
    List<Map<String, dynamic>> allInterests = List<Map<String, dynamic>>.from(
      interestsResponse,
    );

    // REPLACE your current mapping logic with this temporarily
    List<int> selectedInterestIds = (widget.location['location_tags'] as List? ?? [])
        .map((e) {
      final interestData = e['interests'] ?? e['interest'];
      final id = interestData is Map ? interestData['id'] : e['interest_id'];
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

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: const Text(
              "Edit Location Info",
            ),
            titlePadding: const EdgeInsets.fromLTRB(28, 30, 28, 0),
            contentPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
            actionsPadding: const EdgeInsets.fromLTRB(28, 0, 28, 24),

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
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: "Description",
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: addressController,
                    decoration: InputDecoration(
                      labelText: "Address",
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: openTimeController,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: "Open Time",
                          ),
                          onTap: () async {
                            TimeOfDay? pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.now(),
                            );
                            if (pickedTime != null) {
                              setDialogState(() {
                                openTimeController.text = "${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}:00";
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: closedTimeController,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: "Closed Time",
                          ),
                          onTap: () async {
                            TimeOfDay? pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.now(),
                            );
                            if (pickedTime != null) {
                              setDialogState(() {
                                closedTimeController.text = "${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}:00";
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: priceRangeController,
                    decoration: InputDecoration(
                      labelText: "Price Range",
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: "Latitude",
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: longController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: "Longitude",
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    spacing: 10,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Location Image", style: Theme.of(context).textTheme.labelLarge),
                      Text("Tap to modify", style: Theme.of(context).textTheme.bodyLarge),
                    ],
                  ),
                  SizedBox(height: 10,),
                  GestureDetector(
                    onTap: () => _pickImage(setDialogState),
                    child: Container(
                      width: double.infinity,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.grey[400]!, width: 1.5),
                        image: _selectedImage != null
                            ? DecorationImage(image: FileImage(_selectedImage!), fit: BoxFit.cover)
                            : (widget.location["location_pic"] != null
                                ? DecorationImage(image: NetworkImage(widget.location["location_pic"]), fit: BoxFit.cover)
                                : null),
                      ),
                      child: _selectedImage == null && widget.location["location_pic"] == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.upload_rounded, size: 40, color: Colors.grey[600]),
                                const SizedBox(height: 10),
                                Text("Click to upload", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
                              ],
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(height: 25),
                  Text(
                    "Tags:",
                    style: Theme.of(context).textTheme.bodyLarge,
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
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => setDialogState(
                                () => selectedInterestIds.remove(id),
                              ),
                              child: Icon(
                                Icons.close,
                                size: 16,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 8),

                  const Divider(
                    indent: 0,
                    endIndent: 0,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    "Add/Remove Tags:",
                    style: Theme.of(context).textTheme.bodyLarge,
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
                      return TextButton.icon(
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
                              ? Theme.of(context).colorScheme.secondary
                              : Theme.of(context).colorScheme.primary,
                        ),
                        label: Text(
                          interest['name'],
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: isSelected
                                ? Theme.of(context).colorScheme.secondary
                                : Theme.of(context).colorScheme.outline,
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
                onPressed: () => context.pop(),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    // Show loading
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => const Center(child: CircularProgressIndicator()),
                    );

                    String? newImageUrl = widget.location["location_pic"];

                    if (_selectedImage != null) {
                      // 1. Delete old image if exists
                      if (widget.location["location_pic"] != null) {
                        final oldPath = _getStoragePath(widget.location["location_pic"]);
                        if (oldPath.isNotEmpty) {
                          await Supabase.instance.client.storage
                              .from('KakiTravel')
                              .remove([oldPath]);
                        }
                      }

                      // 2. Upload new image
                      final fileName = 'locations/${DateTime.now().millisecondsSinceEpoch}.png';
                      await Supabase.instance.client.storage
                          .from('KakiTravel')
                          .upload(fileName, _selectedImage!);

                      newImageUrl = Supabase.instance.client.storage
                          .from('KakiTravel')
                          .getPublicUrl(fileName);
                    }

                    // 3. Update database
                    await Supabase.instance.client
                        .from('locations')
                        .update({
                          'location_name': nameController.text,
                          'description': descController.text,
                          'location_pic': newImageUrl,
                          'address': addressController.text,
                          'open_time': openTimeController.text.isNotEmpty ? openTimeController.text : null,
                          'closed_time': closedTimeController.text.isNotEmpty ? closedTimeController.text : null,
                          'price_range': priceRangeController.text,
                          'coordinates': (latController.text.isNotEmpty && longController.text.isNotEmpty)
                              ? [double.parse(longController.text), double.parse(latController.text)]
                              : null,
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

                    if (mounted) context.pop(); // Pop loading

                    // Update UI immediately
                    setState(() {
                      widget.location["location_name"] = nameController.text;
                      widget.location["description"] = descController.text;
                      widget.location["location_pic"] = newImageUrl;
                      widget.location["address"] = addressController.text;
                      widget.location["open_time"] = openTimeController.text.isNotEmpty ? openTimeController.text : null;
                      widget.location["closed_time"] = closedTimeController.text.isNotEmpty ? closedTimeController.text : null;
                      widget.location["price_range"] = priceRangeController.text;
                      widget.location["coordinates"] = (latController.text.isNotEmpty && longController.text.isNotEmpty)
                          ? [double.parse(longController.text), double.parse(latController.text)]
                          : null;
                      
                      // Also update tags in the local map to reflect immediately
                      // We can reconstruct the structure expected by build()
                      widget.location['location_tags'] = selectedInterestIds.map((id) {
                        final interest = allInterests.firstWhere((i) => i['id'] == id);
                        return {
                          'interests': {
                            'id': interest['id'],
                            'name': interest['name'],
                            'image': interest['image'],
                          }
                        };
                      }).toList();
                    });

                    if (mounted) context.pop(); // Pop edit dialog

                    widget.onUpdate();

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Updated successfully!")),
                    );
                  } catch (e) {
                    if (mounted) context.pop(); // Pop loading
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Error updating: $e")),
                    );
                  }
                },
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
          TextButton(onPressed: () => context.pop(false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => context.pop(true),
            child: Text("Delete", style: TextStyle(color: Theme.of(context).colorScheme.error )),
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
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Location deleted successfully!")),
          );
          widget.onUpdate(); // Refresh the list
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
    String locationName = locationData["location_name"].trim() ?? "Unknown Location";
    String cityName =
        locationData['cities']?['city_name']?.toString().trim() ?? "No City";
    String description =
        locationData["description"].trim() ?? "No description available.";
    String imageUrl =
        locationData["location_pic"]?.toString().trim() ??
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
        leading: IconButton(
            onPressed: () {
              context.pop();
            },
            icon: Icon(Icons.chevron_left_rounded)
        ),
      ),
      extendBodyBehindAppBar: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              imageUrl,
              width: double.infinity,
              height: 260,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 260,
                width: double.infinity,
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
                    style: Theme.of(context).textTheme.titleLarge
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cityName,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),

                  const SizedBox(height: 16),
                  if (locationData["address"] != null && locationData["address"].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 20, color: Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              locationData["address"],
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (locationData["open_time"] != null || locationData["closed_time"] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_outlined, size: 20, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            "${locationData["open_time"] ?? "N/A"} - ${locationData["closed_time"] ?? "N/A"}",
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  if (locationData["price_range"] != null && locationData["price_range"].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.payments_outlined, size: 20, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            locationData["price_range"],
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  if (locationData["coordinates"] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.map_outlined, size: 20, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            "Coords: ${(locationData["coordinates"] as List)[1]}, ${(locationData["coordinates"] as List)[0]}",
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),

                  SizedBox(height: 24),
                  Text(
                    'Tags:',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 8,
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
                                  style: Theme.of(context).textTheme.bodyLarge,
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
                        child: ElevatedButton.icon(
                          onPressed: _updateLocationInfo,
                          label: Text("Edit"),
                          icon: Icon(Icons.edit),
                        ),
                      ),

                      SizedBox(width: 16),

                      IconButton(
                        onPressed: _deleteLocation,
                        style: IconButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.error,
                            padding: EdgeInsets.all(16),
                            iconSize: 24
                        ),
                        icon: const Icon(Icons.delete),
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
