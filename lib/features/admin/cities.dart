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
                      onPressed: () {},
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        spacing: 8,
                        children: [
                          Icon(Icons.add_rounded), 
                          Text('Add New City'),
                        ]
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
                  ),
                  // tags popup menu
                  Row(
                    spacing: 16,
                    children: [
                      PopupMenuButton<String>(
                        offset: Offset(-1, 4),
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

                          const PopupMenuItem(
                            value: "Food",
                            child: Text("Food")
                          ),

                          const PopupMenuItem(
                            value: "Shopping",
                            child: Text("Shopping"),
                          ),
                        ],
                        child: OutlinedButton.icon(
                          iconAlignment: IconAlignment.end,
                          onPressed: null,
                          label: Text(
                            "Tags",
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
                      // status pop up menu
                      PopupMenuButton<String>(
                        offset: Offset(-1, 4),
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

                    String city_name = "${city["city_name"]}";
                    String city_desc = "${city["desc"]}";

                    String state_name = city['states']?['state_name']?.toString() ?? "No State";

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
                                    city_name,
                                    style: Theme.of(context).textTheme.titleMedium
                                  ),

                                  Text(
                                    state_name,
                                    style: Theme.of(context).textTheme.headlineMedium,
                                  ),

                                  Text(
                                    city_desc,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.black54,
                                    ),
                                  ),

                                  Row(
                                    children: [
                                      Text(
                                        'Tags: ',
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: Colors.black87,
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
