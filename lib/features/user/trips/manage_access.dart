import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:kakitravel/core/services/trip_service.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class ManageAccess extends StatefulWidget {
  final dynamic tripId;
  const ManageAccess({super.key, required this.tripId});

  @override
  State<ManageAccess> createState() => _ManageAccessState();
}

class _ManageAccessState extends State<ManageAccess> {
  bool _isLoading = true;
  String _shareLink = '';
  Map<String, dynamic>? _ownerData;
  List<Map<String, dynamic>> _members = [];
  bool _isOwner = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final trip = await TripService.getTripDetail(widget.tripId);
      final currentUserId = AuthService.currentUserId;

      _isOwner = trip['user'].toString() == currentUserId;
      _shareLink = 'https://kakitravel-web.vercel.app/join/${trip['invite_token']}';

      final ownerRes = await TripService.getTripOwner(widget.tripId);
      final membersRes = await TripService.getTripMembersRows(widget.tripId);

      if (mounted) {
        setState(() {
          _ownerData = ownerRes;
          // Filter out the owner from the members list to prevent double display
          _members = membersRes.where((m) => m['access'] != 'Owner').toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading access data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  void _copyLink() {
    Clipboard.setData(ClipboardData(text: _shareLink));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied')),
    );
  }

  void _shareLinkViaPlus() async {
    final result = await Share.share(
      'Join my trip on KakiTravel: $_shareLink',
      subject: 'Trip Invitation',
    );

    if (result.status == ShareResultStatus.success) {
      print('Thank you for sharing!');
    }
  }

  Future<void> _updatePermission(dynamic memberId, String access) async {
    if (!_isOwner) return;
    try {
      await TripService.updateMemberAccess(memberId, access);
      _loadData(); // Refresh
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _removeMember(dynamic memberId) async {
    if (!_isOwner) return;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: const Text('Are you sure you want to remove this member from the trip?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Remove', style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await TripService.removeMember(memberId);
      _loadData();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Removal failed: $e')));
    }
  }

  String _getTimeAgo(String? dateStr) {
    if (dateStr == null) return 'Not joined';
    try {
      final date = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(date);
      if (diff.inDays > 7) return 'Joined ${(diff.inDays / 7).floor()} week(s) ago';
      if (diff.inDays > 0) return 'Joined ${diff.inDays} day(s) ago';
      return 'Joined today';
    } catch (e) {
      return 'Recently joined';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: const Text('Manage Access'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
        child: Column(
          spacing: 16,
          children: [
            Row(
              spacing: 16,
              children: [
                Icon(
                  Icons.link_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                Text(
                  'Share Trip Link',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Text(
                _shareLink,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Row(
              spacing: 16,
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _copyLink,
                    label: const Text('Copy Link'),
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _shareLinkViaPlus,
                    label: const Text('Share'),
                    icon: const Icon(Icons.share_rounded),
                  ),
                ),
              ],
            ),
            const Divider(),
            Row(
              spacing: 10,
              children: [
                Icon(
                  Icons.groups_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                Text(
                  'Members',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                Expanded(
                    child: Text(
                      '${_members.length + 1} people',
                      textAlign: TextAlign.right,
                    )
                ),
              ],
            ),
            //owner
            Column(
              spacing: 24,
              children: [
                if (_ownerData != null)
                  Row(
                    spacing: 16,
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundImage: _ownerData?['user']?['profile_pic'] != null 
                            ? NetworkImage(_ownerData!['user']['profile_pic']) 
                            : const AssetImage('assets/images/default_profile.png') as ImageProvider,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Row(
                            spacing: 12,
                            children: [
                              Text(
                                _ownerData?['user']?['username'] ?? 'Owner',
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                child: Text(
                                  'Owner',
                                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: Theme.of(context).colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Creator',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                
                // dynamic members list
                ..._members.map((member) {
                  final userData = member['user'];
                  final String currentAccess = member['access'] ?? 'Viewer';

                  return Row(
                    spacing: 16,
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundImage: userData?['profile_pic'] != null 
                            ? NetworkImage(userData['profile_pic']) 
                            : const AssetImage('assets/images/default_profile.png') as ImageProvider,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  spacing: 12,
                                  children: [
                                    Text(
                                      userData?['username'] ?? 'User',
                                      style: Theme.of(context).textTheme.headlineMedium,
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: currentAccess == 'Editor' 
                                          ? Theme.of(context).colorScheme.secondary 
                                          : Theme.of(context).colorScheme.tertiary,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      child: Text(
                                        currentAccess,
                                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                          color: Theme.of(context).colorScheme.onPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_isOwner)
                                  TextButton(
                                    onPressed: () => _removeMember(member['id']),
                                    style: TextButton.styleFrom(
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                    ),
                                    child: Icon(
                                      Icons.person_remove_rounded,
                                      color: Theme.of(context).colorScheme.error,
                                    )
                                  )
                              ],
                            ),
                            Text(
                              _getTimeAgo(member['created_at']),
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                            SegmentedButton<String>(
                              style: SegmentedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.onPrimary,
                                selectedBackgroundColor: Theme.of(context).colorScheme.primary,
                                selectedForegroundColor: Theme.of(context).colorScheme.onPrimary,
                                foregroundColor: Theme.of(context).colorScheme.primary,
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                textStyle: Theme.of(context).textTheme.labelLarge,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment<String>(
                                  value: 'Editor',
                                  label: Text('Editor'),
                                  icon: Icon(Icons.edit_note_rounded)
                                ),
                                ButtonSegment<String>(
                                  value: 'Viewer',
                                  label: Text('Viewer'),
                                  icon: Icon(Icons.search_rounded)
                                ),
                              ],
                              selected: {currentAccess},
                              onSelectionChanged: _isOwner 
                                ? (Set<String> newSelection) => _updatePermission(member['id'], newSelection.first)
                                : null,
                            )
                          ],
                        ),
                      )
                    ],
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
