import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
    final idValue = widget.location['id'];

    // Controllers initialized with existing data
    final nameController = TextEditingController(text: widget.location["location_name"]);
    final descController = TextEditingController(text: widget.location["description"]);
    final imgController = TextEditingController(text: widget.location["location_pic"]);
    final addressController = TextEditingController(text: widget.location["address"]);
    final priceController = TextEditingController(text: widget.location["price_range"]?.toString() ?? "0");

    final interestsResponse = await Supabase.instance.client
        .from('interests')
        .select('id, name, image');
    List<Map<String, dynamic>> allInterests = List<Map<String, dynamic>>.from(interestsResponse);

    List<int> selectedInterestIds = (widget.location['location_tags'] as List? ?? [])
        .map((e) {
      final id = e['interest']?['id'] ?? e['interest_id'];
      return id != null ? int.tryParse(id.toString()) : null;
    })
        .whereType<int>()
        .toList();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Map<String, dynamic> getInterestDetails(int id) =>
              allInterests.firstWhere((i) => i['id'] == id);

          final inputBorder = OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xff1a4d8c), width: 1.5),
          );

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("Edit Location Info"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: nameController, decoration: InputDecoration(labelText: "Location Name", filled: true, fillColor: Colors.grey[100], border: inputBorder, enabledBorder: inputBorder)),
                  const SizedBox(height: 16),
                  TextField(controller: descController, maxLines: 3, decoration: InputDecoration(labelText: "Description", filled: true, fillColor: Colors.grey[100], border: inputBorder, enabledBorder: inputBorder)),
                  const SizedBox(height: 16),
                  TextField(controller: imgController, decoration: InputDecoration(labelText: "Image URL", filled: true, fillColor: Colors.grey[100], border: inputBorder, enabledBorder: inputBorder)),
                  const SizedBox(height: 16),
                  // New Address Field
                  TextField(controller: addressController, decoration: InputDecoration(labelText: "Address", filled: true, fillColor: Colors.grey[100], border: inputBorder, enabledBorder: inputBorder)),
                  const SizedBox(height: 16),
                  // New Price Field
                  TextField(controller: priceController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: "Price Range", filled: true, fillColor: Colors.grey[100], border: inputBorder, enabledBorder: inputBorder)),

                  const SizedBox(height: 25),
                  Text("Tags:", style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: selectedInterestIds.map((id) {
                      final interest = getInterestDetails(id);
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade300)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.network(interest['image'] ?? '', width: 20, height: 20, errorBuilder: (c, e, s) => const Icon(Icons.category, size: 18)),
                            const SizedBox(width: 8),
                            Text(interest['name'], style: Theme.of(context).textTheme.bodyMedium),
                            const SizedBox(width: 8),
                            GestureDetector(onTap: () => setDialogState(() => selectedInterestIds.remove(id)), child: Icon(Icons.close, size: 16, color: Theme.of(context).colorScheme.error)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(),
                  Text("Add/Remove Tags:", style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: allInterests.map((interest) {
                      final isSelected = selectedInterestIds.contains(interest['id']);
                      return TextButton.icon(
                        onPressed: () => setDialogState(() => isSelected ? selectedInterestIds.remove(interest['id']) : selectedInterestIds.add(interest['id'])),
                        icon: Icon(isSelected ? Icons.check : Icons.add, size: 16, color: isSelected ? Colors.green : const Color(0xff1a4d8c)),
                        label: Text(interest['name'], style: TextStyle(fontSize: 13, color: isSelected ? Colors.green : const Color(0xff1a4d8c))),
                        style: OutlinedButton.styleFrom(side: BorderSide(color: isSelected ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.outline), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () async {
                  try {
                    await Supabase.instance.client.from('locations').update({
                      'location_name': nameController.text,
                      'description': descController.text,
                      'location_pic': imgController.text,
                      'address': addressController.text,
                      'price_range': int.tryParse(priceController.text) ?? 0,
                    }).eq('id', idValue);

                    await Supabase.instance.client.from('location_tags').delete().eq('location', idValue);
                    final newTags = selectedInterestIds.map((id) => {'location': idValue, 'interest': id}).toList();
                    if (newTags.isNotEmpty) await Supabase.instance.client.from('location_tags').insert(newTags);

                    if (!context.mounted) return;
                    Navigator.pop(context);
                    widget.onUpdate();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Updated successfully!")));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error updating: $e")));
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
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text("Delete", style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await Supabase.instance.client.from('locations').delete().eq('id', widget.location['id']);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location deleted successfully!")));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationData = widget.location;
    String locationName = locationData["location_name"] ?? "Unknown Location";
    String cityName = locationData['cities']?['city_name']?.toString() ?? "No City";
    String description = locationData["description"] ?? "No description available.";
    String imageUrl = locationData["location_pic"]?.toString() ?? 'https://via.placeholder.com/400';

    // Extract new fields
    String address = locationData["address"] ?? "No address provided.";
    int price = int.tryParse(locationData["price_range"]?.toString() ?? "0") ?? 0;

    final List<Map<String, String>> tagDetails = (locationData['location_tags'] as List? ?? [])
        .map((entry) => {
      "name": entry['interests']['name'].toString(),
      "image": entry['interests']['image'].toString(),
    })
        .toList();

    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.chevron_left_rounded))),
      extendBodyBehindAppBar: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(imageUrl, width: double.infinity, height: 260, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(height: 260, color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 50))),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(locationName, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(cityName, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 16),

                  // Display Address
                  Row(children: [const Icon(Icons.location_on, size: 16, color: Colors.grey), const SizedBox(width: 8), Expanded(child: Text(address, style: Theme.of(context).textTheme.bodyMedium))]),
                  const SizedBox(height: 8),

                  // Display Price
                  Row(children: [const Icon(Icons.attach_money, size: 16, color: Colors.grey), const SizedBox(width: 8), Text("Price Range: $price", style: Theme.of(context).textTheme.bodyMedium)]),
                  const SizedBox(height: 24),

                  Text('Description', style: Theme.of(context).textTheme.bodyLarge),
                  Text(description, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 24),
                  Text('Tags:', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: tagDetails.map((tag) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade300)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [Image.network(tag['image']!, width: 20, height: 20, errorBuilder: (c, e, s) => const Icon(Icons.category, size: 18)), const SizedBox(width: 8), Text(tag['name']!, style: Theme.of(context).textTheme.bodyLarge)]),
                    )).toList(),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: ElevatedButton.icon(onPressed: _updateLocationInfo, label: const Text("Edit"), icon: const Icon(Icons.edit))),
                      const SizedBox(width: 16),
                      IconButton(onPressed: _deleteLocation, style: IconButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error, padding: const EdgeInsets.all(16)), icon: const Icon(Icons.delete)),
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