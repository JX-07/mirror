import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CitiesInfo extends StatefulWidget {
  // 1. Add the city map to the constructor so the data can be passed here
  final Map<String, dynamic> city;

  const CitiesInfo({super.key, required this.city});

  @override
  State<CitiesInfo> createState() => _CitiesInfoState();
}

class _CitiesInfoState extends State<CitiesInfo> {

  Future<void> _updateCityInfo() async {
    final idValue = widget.city['id'];

    final nameController = TextEditingController(text: widget.city["city_name"]);
    final descController = TextEditingController(text: widget.city["desc"]);
    final imgController = TextEditingController(text: widget.city["city_pic"]);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit City Info"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: "City Name")),
              TextField(controller: descController, decoration: const InputDecoration(labelText: "Description")),
              TextField(controller: imgController, decoration: const InputDecoration(labelText: "Image URL")),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              try {
                // 1. Perform the update and capture the response
                final response = await Supabase.instance.client
                    .from('cities')
                    .update({
                  'city_name': nameController.text,
                  'desc': descController.text,
                  'city_pic': imgController.text,
                })
                    .eq('id', idValue ?? 0)
                    .select();

                // 2. Debugging: Print to console to see what Supabase returns
                print("Supabase Response: $response");

                // 3. Check if the list is not empty (Update was successful)
                if (response.isNotEmpty) {
                  setState(() {
                    widget.city["city_name"] = nameController.text;
                    widget.city["desc"] = descController.text;
                    widget.city["city_pic"] = imgController.text;
                  });

                  if (mounted) Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Updated successfully!")),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("No city found with that ID.")),
                  );
                }
              } catch (e) {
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
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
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
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1a4d8c),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    stateName,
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
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      height: 1.5, // Better readability for paragraphs
                    ),
                  ),

                  SizedBox(height: 30),
                  // Spacer(), // make the components stick to bottom
                  //
                  Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsetsGeometry.symmetric(
                            vertical: 10,
                            horizontal: 5,
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _updateCityInfo,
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

                      SizedBox(width: 5,),

                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: SizedBox(
                          width: 50,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _deleteCity,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              elevation: 0,
                              // padding: EdgeInsets.zero ensures the icon stays centered
                              padding: EdgeInsets.zero,
                              side: BorderSide(
                                color: Colors.grey.shade300,
                              ),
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