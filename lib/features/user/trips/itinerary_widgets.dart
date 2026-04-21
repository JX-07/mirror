import 'package:flutter/material.dart';

Widget buildItinerary(BuildContext context, {
  required ScrollController galleryController,
  required List<Map<String, dynamic>> gallery,
  required bool isGalleryLoading,
  required int totalDays,
  required int selectedDay,
  required Function(int) onDaySelected,
  required Function() onAddDay,
  required List<Map<String, dynamic>> places,
  required bool isPlacesLoading,
  required Function(Map<String, dynamic>) onTransportTap,
  required Function(int, String) onRemarkUpdate,
  required Function(int) onTimeTap,
  required Function(int) onDeletePlace,
  required Function(int) onAddPlace,
  required Function() onAddGallery,
  required Function(Map<String, dynamic>) onGalleryTap,
  required Function() onViewAllGallery,
  required Function(int) onAddAttachment,
  required Function(Map<String, dynamic>) onViewAttachment,
  required Function(Map<String, dynamic>) onDeleteAttachment,
  bool isViewer = false,
}) {
  return Padding(
    padding: const EdgeInsets.all(18),
    child: Column(
      spacing: 16,
      children: [
        // Gallery
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Gallery', style: Theme.of(context).textTheme.titleLarge),
            if (!isViewer)
              ElevatedButton.icon(
                onPressed: onAddGallery,
              label: const Text('Add'),
              icon: const Icon(Icons.add_rounded),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
        if (gallery.isEmpty && !isGalleryLoading)
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outline.withAlpha(30),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text('No images has been added yet to the gallery'),
            ),
          )
        else
          ScrollbarTheme(
            data: const ScrollbarThemeData(crossAxisMargin: -20),
            child: Scrollbar(
              controller: galleryController,
              thumbVisibility: true,
              interactive: true,
              thickness: 4,
              radius: const Radius.circular(16),
              child: SizedBox(
                height: 120,
                child: ListView.builder(
                  controller: galleryController,
                  scrollDirection: Axis.horizontal,
                  itemCount: gallery.length > 5 ? 6 : gallery.length,
                  itemBuilder: (context, index) {
                    if (index == 5 && gallery.length > 5) {
                      return GestureDetector(
                        onTap: onViewAllGallery,
                        child: Container(
                          width: MediaQuery.of(context).size.width * 0.4,
                          margin: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(context).colorScheme.outline.withAlpha(50),
                                blurRadius: 1,
                                offset: const Offset(1, 2),
                              ),
                            ],
                            borderRadius: BorderRadius.circular(16),
                            color: Theme.of(context).colorScheme.onSurfaceVariant.withAlpha(100),
                          ),
                          clipBehavior: Clip.antiAlias,
                          alignment: Alignment.center,
                          child: Text(
                            '+ ${gallery.length - 5} \nmore',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    final item = gallery[index];
                    return GestureDetector(
                      onTap: () => onGalleryTap(item),
                      child: Container(
                        width: MediaQuery.of(context).size.width * 0.4,
                        margin: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.outline.withAlpha(50),
                              blurRadius: 2,
                              offset: const Offset(1, 2),
                            ),
                          ],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          item['pic'] ?? '',
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(child: CircularProgressIndicator());
                          },
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Theme.of(context).colorScheme.outline.withAlpha(50),
                            child: const Icon(Icons.broken_image, size: 40),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        // Days
        SizedBox(
          height: 60,
          child: Center(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: totalDays + 1,
              itemBuilder: (context, index) {
                if (totalDays == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: Center(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Add Day 1'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          foregroundColor: Theme.of(context).colorScheme.outline,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                            width: 2,
                          ),
                        ),
                        onPressed: isViewer ? null : onAddDay,
                      ),
                    ),
                  );
                }

                if (index == totalDays) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: Center(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text('Add Day ${totalDays + 1}'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          foregroundColor: Theme.of(context).colorScheme.outline,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                            width: 2,
                          ),
                        ),
                        onPressed: isViewer ? null : onAddDay,
                      ),
                    ),
                  );
                }
                final dayNum = index + 1;
                final isSelected = selectedDay == dayNum;
                return Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: ChoiceChip(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    label: Text('Day $dayNum'),
                    labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: isSelected
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.primary,
                    ),
                    selected: isSelected,
                    selectedColor: Theme.of(context).colorScheme.primary,
                    backgroundColor: Theme.of(context).colorScheme.onPrimary,
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                    ),
                    onSelected: (bool selected) {
                      if (selected) onDaySelected(dayNum);
                    },
                  ),
                );
              },
            ),
          ),
        ),
        // Activities header and places list - only show if there are days
        if (totalDays > 0) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Day $selectedDay ',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                Text(
                  '${places.length} Places',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
          // Places list
          if (isPlacesLoading)
            const Center(child: CircularProgressIndicator())
          else
            ...places.map((place) {
              final int index = places.indexOf(place);
              final location = place['location'];
              final city = location?['cities'];
              final int placeId = place['id'] as int;

              return Column(
                children: [
                  _buildTransportConnector(context, place, onTransportTap, isViewer: isViewer),
                  SizedBox(height: 16),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              child: Text(
                                '${index + 1}',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: VerticalDivider(
                                thickness: 3,
                                color: Theme.of(context).colorScheme.outline,
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              spacing: 16,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 160,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: Theme.of(context).colorScheme.onPrimary,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.network(
                                    location?['location_pic'] ?? '',
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(child: CircularProgressIndicator());
                                    },
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      color: Theme.of(context).colorScheme.outline.withAlpha(50),
                                      child: const Icon(Icons.broken_image, size: 40),
                                    ),
                                  ),
                                ),
                                Column(
                                  spacing: 8,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            location?['location_name'] ?? 'Unknown Place',
                                            style: Theme.of(context).textTheme.headlineLarge,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (!isViewer)
                                          TextButton(
                                            onPressed: () => onDeletePlace(placeId),
                                            style: ButtonStyle(
                                                padding: WidgetStatePropertyAll(EdgeInsets.zero),
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                minimumSize: WidgetStatePropertyAll(Size.zero)
                                            ),
                                            child: Icon(
                                              Icons.delete_rounded,
                                              size: 20,
                                              color: Theme.of(context).colorScheme.error,
                                            ),
                                          ),
                                      ],
                                    ),
                                    TextField(
                                      controller: TextEditingController(text: place['remarks'] ?? '')
                                        ..selection = TextSelection.fromPosition(
                                          TextPosition(offset: (place['remarks'] ?? '').length),
                                        ),
                                      decoration: const InputDecoration(
                                        hintText: 'Tap to add remarks.',
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      readOnly: isViewer,
                                      onSubmitted: (value) => onRemarkUpdate(placeId, value),
                                    ),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          spacing: 8,
                                          children: [
                                            Icon(
                                              Icons.location_on_rounded,
                                              color: Theme.of(context).colorScheme.primary,
                                              size: 18,
                                            ),
                                            Text(
                                              city?['city_name'] ?? 'Unknown City',
                                              style: Theme.of(context).textTheme.bodyLarge,
                                            ),
                                          ],
                                        ),
                                        Row(
                                          spacing: 8,
                                          children: [
                                            Icon(
                                              Icons.access_time_rounded,
                                              color: Theme.of(context).colorScheme.primary,
                                            ),
                                            InkWell(
                                              onTap: isViewer ? null : () => onTimeTap(placeId),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context).colorScheme.outline.withAlpha(80),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                child: Text(
                                                  place['visit_time'] != null
                                                      ? (place['visit_time'] as String).substring(0, 5)
                                                      : 'Set Time',
                                                  style: Theme.of(context).textTheme.bodyLarge,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    _buildAttachmentSection(context, place, placeId, onAddAttachment, onViewAttachment, onDeleteAttachment, isViewer: isViewer),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isViewer ? null : () => onAddPlace(selectedDay),
              label: const Text('Add Place'),
              icon: const Icon(Icons.add_rounded),
              style: ElevatedButton.styleFrom(
                elevation: 0,
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
      ],
    ),
  );
}

Widget _buildTransportConnector(
    BuildContext context,
    Map<String, dynamic> place,
    Function(Map<String, dynamic>) onTransportTap, {
      required bool isViewer,
    }) {
  final String? transport = place['transport'] as String?;
  final String? dist = place['distance'] as String?;
  final String? time = place['travel_time'] as String?;
  final hasTransport = transport != null;

  return IntrinsicHeight(
    child: Row(
      children: [
        SizedBox(
          height: double.infinity,
          child: VerticalDivider(
            thickness: 3,
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Theme.of(context).colorScheme.onPrimary,
              ),
              child: InkWell(
                onTap: isViewer ? null : () => onTransportTap(place),
                child: Column(
                  spacing: hasTransport ? 10 : 0,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          spacing: 8,
                          children: [
                            if (hasTransport)
                              Icon(
                                _getTransportIcon(transport),
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            Text(
                              transport ?? 'Select transport method',
                              style: hasTransport
                                  ? Theme.of(context).textTheme.headlineLarge?.copyWith(height: 1.0)
                                  : Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                    if (hasTransport && (dist != null || time != null))
                      Row(
                        spacing: 10,
                        children: [
                          if (time != null)
                            Text(
                              time,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.outlineVariant.withAlpha(120),
                              ),
                            ),
                          if (dist != null)
                            Text(
                              dist,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.outlineVariant.withAlpha(120),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

IconData _getTransportIcon(String transport) {
  switch (transport) {
    case 'Car':
      return Icons.directions_car_rounded;
    case 'Bus':
      return Icons.directions_bus_rounded;
    case 'Walk':
      return Icons.directions_walk_rounded;
    case 'Bike':
      return Icons.directions_bike_rounded;
    default:
      return Icons.directions_car_rounded;
  }
}

Widget _buildAttachmentSection(
    BuildContext context,
    Map<String, dynamic> place,
    int placeId,
    Function(int) onAddAttachment,
    Function(Map<String, dynamic>) onViewAttachment,
    Function(Map<String, dynamic>) onDeleteAttachment,
    {bool isViewer = false}
    ) {
  final hasAttachment = place['attachment'] != null;
  final attachmentName = place['attachment_name'] ?? 'Attachment';

  if (!hasAttachment) {
    return InkWell(
      onTap: isViewer ? null : () => onAddAttachment(placeId),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onPrimary,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          spacing: 10,
          children: [
            const Icon(Icons.attach_file_rounded, color: Colors.grey),
            Text(
              'Upload attachment',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  return Row(
    spacing: 10,
    children: [
      Expanded(
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onPrimary,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 50,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline.withAlpha(80),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: place['attachment'].toLowerCase().endsWith('.pdf')
                    ? Icon(Icons.picture_as_pdf_outlined, color: Theme.of(context).colorScheme.error)
                    : Image.network(
                  place['attachment'],
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 24),
                ),
              ),
              Expanded(
                child: Text(
                  attachmentName,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ),
              ElevatedButton(
                onPressed: () => onViewAttachment(place),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: Theme.of(context).textTheme.bodyLarge,
                ),
                child: const Text('View'),
              ),
            ],
          ),
        ),
      ),
      if (!isViewer)
        TextButton(
          onPressed: () => onDeleteAttachment(place),
          style: ButtonStyle(
            padding: WidgetStatePropertyAll(EdgeInsets.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            minimumSize: WidgetStatePropertyAll(Size.zero)
          ),
          child: Icon(Icons.remove_rounded, color: Theme.of(context).colorScheme.error, size: 20),
        ),
    ],
  );
}

Widget buildExpenses(BuildContext context, {
  required double mySpent,
  required double tripTotal,
  required List<Map<String, dynamic>> expenses,
  required List<Map<String, dynamic>> settlements,
  required bool isExpanded,
  required VoidCallback onToggleExpanded,
  required Function() onAddExpense,
  required Function(Map<String, dynamic>) onEditExpense,
  required Function(int, bool) onToggleSettled,
  required Function(int) onDeleteExpense,
  required String currentUserId,
  bool isViewer = false,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 24,
    children: [
      // Header Section
      Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Spent',
                  style: Theme.of(context).textTheme.headlineLarge
                ),
                Text(
                  'RM ${mySpent.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge
                ),
                const SizedBox(height: 4),
                Text(
                  'Trip Total: RM ${tripTotal.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            if (!isViewer)
              ElevatedButton.icon(
                onPressed: onAddExpense,
                label: const Text('Add'),
                icon: const Icon(Icons.add_rounded, size: 18),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
      ),

      // Pending Settlements Card
      if (settlements.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.withAlpha(50)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(5),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Text(
                  'Pending Settlements',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ...settlements.map((s) => _buildSettlementRow(context, s)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 24,
                  children: [
                    _buildLegendItem(context, Theme.of(context).colorScheme.error, 'You owe them'),
                    _buildLegendItem(context, Theme.of(context).colorScheme.secondary, 'Who owes you'),
                  ],
                ),
              ],
            ),
          ),
        ),

      // Transactions Section
      Column(
        spacing: 12,
        children: [
          InkWell(
            onTap: onToggleExpanded,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Transactions',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 200),
                    turns: isExpanded ? 0 : -0.25, // -90 degrees
                    child: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            if (expenses.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Text('No transactions yet'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: expenses.length,
                itemBuilder: (context, index) {
                  return _buildTransactionCard(context, expenses[index], currentUserId, onEditExpense, onToggleSettled, onDeleteExpense, isViewer: isViewer);
                },
              ),
        ],
      ),
    ],
  );
}

Widget _buildSettlementRow(BuildContext context, Map<String, dynamic> settlement) {
  final double amount = (settlement['amount'] ?? 0).toDouble();
  final bool isNegative = amount < 0;
  final color = isNegative ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.secondary;

  return Padding(
    padding: const EdgeInsets.only(bottom: 12.0),
    child: Row(
      spacing: 12,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundImage: settlement['profile_pic'] != null
              ? NetworkImage(settlement['profile_pic'])
              : const AssetImage('assets/images/default_profile.png'),
        ),
        Expanded(
          child: Text(
            settlement['username'],
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        Text(
          '${isNegative ? '-' : '+'}RM ${amount.abs().toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: color,
          ),
        ),
      ],
    ),
  );
}

Widget _buildLegendItem(BuildContext context, Color color, String label) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      Container(
        width: 16,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.grey.shade600,
        ),
      ),
    ],
  );
}

Widget _buildTransactionCard(BuildContext context, Map<String, dynamic> expense, String currentUserId, Function(Map<String, dynamic>) onEditExpense, Function(int, bool) onToggleSettled, Function(int) onDeleteExpense, {bool isViewer = false}) {
  final String category = expense['paid_for'] ?? 'General';
  final String name = expense['name'] ?? 'Expense';
  final double totalAmount = (expense['amount'] ?? 0).toDouble();
  final String payerName = expense['paid_by_member']?['user']?['username'] ?? 'Unknown';
  final bool isMePayer = expense['paid_by_member']?['user']?['id'].toString() == currentUserId.toString();
  
  final List members = expense['expense_member'] ?? [];

  return InkWell(
    onTap: (isMePayer && !isViewer) ? () => onEditExpense(expense) : null,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onPrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(getCategoryIcon(category), size: 18),
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.headlineLarge,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'RM ${totalAmount.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.headlineLarge
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              Text(
                'Paid by $payerName${isMePayer ? ' (You)' : ''}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              ...members.map((m) {
                final userInfo = m['trip_member_info']?['user'];
                final isMe = userInfo?['id'].toString() == currentUserId.toString();
                final isPayer = m['trip_member'] == expense['paid_by'];
                final double amount = (m['amount_pay'] ?? 0).toDouble();
                
                return Row(
                  spacing: 12,
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundImage: userInfo?['profile_pic'] != null
                          ? NetworkImage(userInfo?['profile_pic'])
                          : const AssetImage('assets/images/default_profile.png'),
                    ),
                    Expanded(
                      child: Text(
                        '${userInfo?['username'] ?? 'User'}${isMe ? ' (You)' : ''}',
                        style: Theme.of(context).textTheme.headlineMedium,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    Text(
                      'RM ${amount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (!isPayer)
                      GestureDetector(
                        onTap: (isMePayer && !isViewer) ? () => onToggleSettled(m['id'], !(m['settled'] ?? false)) : null,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (m['settled'] ?? false)
                                ? Theme.of(context).colorScheme.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: (m['settled'] ?? false)
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey.shade300,
                              width: 2,
                            ),
                          ),
                          child: (m['settled'] ?? false)
                              ? const Icon(Icons.check, size: 16, color: Colors.white)
                              : null,
                        ),
                      ),
                  ],
                );
              }),
            ],
          ),
          if (isMePayer && !isViewer)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: double.infinity,
                child: Row(
                  spacing: 16,
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => onEditExpense(expense),
                        icon: const Icon(Icons.edit_rounded, size: 16),
                        label: const Text('Edit'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                        onPressed: () => onDeleteExpense(expense['id']),
                        icon: Icon(Icons.delete_rounded, color: Theme.of(context).colorScheme.error,)
                    )
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

IconData getCategoryIcon(String category) {
  switch (category) {
    case 'Accommodation':
      return Icons.hotel_rounded;
    case 'Transports':
      return Icons.directions_bus_rounded;
    case 'Food':
      return Icons.restaurant_rounded;
    case 'Phone Bill':
      return Icons.phone_android_rounded;
    case 'Entertainment':
      return Icons.sports_esports_rounded;
    default:
      return Icons.category_rounded;
  }
}