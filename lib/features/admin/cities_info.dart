import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CitiesInfo extends StatefulWidget {
  final Map<String, dynamic> city;

  const CitiesInfo({super.key, required this.city});

  @override
  State<CitiesInfo> createState() => _CitiesInfoState();
}

class _CitiesInfoState extends State<CitiesInfo> {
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
      // Budget name is KakiTravel (case-insensitive check might be needed)
      final index = segments.indexWhere((s) => s.toLowerCase() == 'kakitravel');
      return index != -1 ? segments.sublist(index + 1).join('/') : '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _updateCityInfo() async {
    final idValue = widget.city['id'];
    final nameController = TextEditingController(text: widget.city["city_name"]);
    final descController = TextEditingController(text: widget.city["desc"]);
    _selectedImage = null; // Reset for this edit session

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Edit City Info"),
          titlePadding: const EdgeInsets.fromLTRB(28, 30, 28, 0),
          contentPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
          actionsPadding: const EdgeInsets.fromLTRB(28, 0, 28, 24),

          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                TextField(controller: nameController, decoration: const InputDecoration(labelText: "City Name")),
                SizedBox(height: 24,),
                TextField(controller: descController, decoration: const InputDecoration(labelText: "Description",), maxLines: 3),
                SizedBox(height: 24,),
                Row(
                  spacing: 10,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("City Image", style: Theme.of(context).textTheme.labelLarge),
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
                          : (widget.city["city_pic"] != null
                              ? DecorationImage(image: NetworkImage(widget.city["city_pic"]), fit: BoxFit.cover)
                              : null),
                    ),
                    child: _selectedImage == null && widget.city["city_pic"] == null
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
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                try {
                  // Show loading
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(child: CircularProgressIndicator()),
                  );

                  String? newImageUrl = widget.city["city_pic"];

                  if (_selectedImage != null) {
                    // 1. Delete old image if exists
                    if (widget.city["city_pic"] != null) {
                      final oldPath = _getStoragePath(widget.city["city_pic"]);
                      if (oldPath.isNotEmpty) {
                        await Supabase.instance.client.storage
                            .from('KakiTravel')
                            .remove([oldPath]);
                      }
                    }

                    // 2. Upload new image
                    final fileName = 'cities/${DateTime.now().millisecondsSinceEpoch}.png';
                    await Supabase.instance.client.storage
                        .from('KakiTravel')
                        .upload(fileName, _selectedImage!);

                    newImageUrl = Supabase.instance.client.storage
                        .from('KakiTravel')
                        .getPublicUrl(fileName);
                  }

                  // 3. Update database
                  final response = await Supabase.instance.client
                      .from('cities')
                      .update({
                        'city_name': nameController.text,
                        'desc': descController.text,
                        'city_pic': newImageUrl,
                      })
                      .eq('id', idValue ?? 0)
                      .select();

                  if (mounted) Navigator.pop(context); // Pop loading

                  if (response.isNotEmpty) {
                    setState(() {
                      widget.city["city_name"] = nameController.text;
                      widget.city["desc"] = descController.text;
                      widget.city["city_pic"] = newImageUrl;
                    });

                    if (mounted) Navigator.pop(context); // Pop edit dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Updated successfully!")),
                    );
                  }
                } catch (e) {
                  if (mounted) Navigator.pop(context); // Pop loading
                  print("Error updating city: $e");
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error: $e")),
                  );
                }
              },
              child: const Text("Save Changes"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteCity() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete City"),
        content: const Text("Are you sure you want to delete this city?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Delete", style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final response = await Supabase.instance.client
            .from('cities')
            .delete()
            .eq('id', widget.city['id'])
            .select();

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("City deleted successfully!")),
          );
        }
      } catch (e) {
        print("Error deleting city: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error deleting city: $e")),
          );
        }
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final cityData = widget.city;
    String cityName = cityData["city_name"] ?? "Unknown City";
    String stateName = cityData['states']?['state_name']?.toString() ?? "No State";
    String description = cityData["desc"] ?? "No description available.";
    String imageUrl = cityData["city_pic"]?.toString() ?? 'https://via.placeholder.com/400';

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
                color: Colors.grey[200],
                child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cityName,
                    style: Theme.of(context).textTheme.titleLarge
                  ),
                  const SizedBox(height: 8),
                  Text(
                    stateName,
                    style: Theme.of(context).textTheme.bodyLarge
                  ),
                  const SizedBox(height: 24),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),

                  SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _updateCityInfo,
                          label: Text("Edit"),
                          icon: Icon(Icons.edit),
                        ),
                      ),

                      SizedBox(width: 16),

                      IconButton(
                        onPressed: _deleteCity,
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