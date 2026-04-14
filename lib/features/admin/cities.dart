import 'package:flutter/material.dart';
import 'package:kakitravel/core/theme/app_colors.dart';
import 'package:kakitravel/core/theme/app_text_styles.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Cities extends StatefulWidget {
  const Cities({super.key});

  @override
  State<Cities> createState() => _CitiesState();
}

class _CitiesState extends State<Cities> {
  List<String> SelectedTags = [];
  final List<String> availableTags = ['Culture', 'Nature', 'Food', 'Adventure'];

  Future<List<Map<String, dynamic>>> fetchCities() async {
    final response = await Supabase.instance.client
        .from('cities')
        .select('city_name, desc, city_pic, states(state_name)');
    return List<Map<String, dynamic>>.from(response);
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
                      onPressed: () {},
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
                    SizedBox(
                      width: 800,
                      child: TextField(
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
                          "Tags",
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

                    SizedBox(width: 15),
                    // status pup up menu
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
                    childAspectRatio: 0.58,
                  ),
                  itemBuilder: (context, index) {
                    final city = cities[index];

                    String city_name = "${city["city_name"]}";
                    String city_desc = "${city["desc"]}";

                    String state_name =
                        city['states']?['state_name']?.toString() ?? "No State";

                    String? cityPic = city["city_pic"]?.toString();

                    return Container(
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
                                  height: 250,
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

                                SizedBox(height: 5),

                                Text(
                                  'Description',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                Text(
                                  city_desc,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w200,
                                    color: Colors.black,
                                  ),
                                ),

                                SizedBox(height: 15),

                                Row(
                                  children: [
                                    Text(
                                      'Tags: ',
                                      style: TextStyle(
                                        color: Colors.blueGrey,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          Spacer(), // make the components stick to bottom

                          Row(
                            children: [
                              Padding(
                                padding: EdgeInsetsGeometry.symmetric(vertical: 20 , horizontal: 10),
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
