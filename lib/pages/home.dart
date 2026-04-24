import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tipian/pages/chat_page.dart';
import 'package:tipian/pages/map.dart';
import 'package:tipian/pages/profile.dart';
import 'package:tipian/core/app_colors.dart';

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------
const _kAnnouncements = 'announcements';
const _kDiscussions = 'discussions';
const Color _kBrand = Color(0xFFFFC50D);
const Color _kBrandDark = Color(0xFFE6AE00);

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------
class CommunityDashboard extends StatefulWidget {
  const CommunityDashboard({super.key});

  @override
  State<CommunityDashboard> createState() => _CommunityDashboardState();
}

class _CommunityDashboardState extends State<CommunityDashboard> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  String? _username;
  String? _selectedTag;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadUsername();
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (!mounted) return;
    setState(() => _searchTerm = _searchController.text.trim().toLowerCase());
  }

  Future<void> _loadUsername() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) setState(() => _username = 'TIPian');
      return;
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();
    if (!mounted) return;
    final data = doc.data();
    setState(() {
      _username =
          data?['username'] as String? ??
          currentUser.email?.split('@').first ??
          'TIPian';
    });
  }

  Future<void> _deleteDoc(String collection, String docId) =>
      FirebaseFirestore.instance.collection(collection).doc(docId).delete();

  Future<void> _toggleLike(String docId, List<String> currentLikers) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final ref = FirebaseFirestore.instance.collection(_kDiscussions).doc(docId);
    if (currentLikers.contains(uid)) {
      await ref.update({
        'likedBy': FieldValue.arrayRemove([uid]),
        'likes': FieldValue.increment(-1),
      });
    } else {
      await ref.update({
        'likedBy': FieldValue.arrayUnion([uid]),
        'likes': FieldValue.increment(1),
      });
    }
  }

  bool _matchesSearch(Map<String, dynamic> data) {
    if (_searchTerm.isEmpty) return true;
    final title = (data['title'] as String? ?? '').toLowerCase();
    final body = (data['body'] as String? ?? '').toLowerCase();
    return title.contains(_searchTerm) || body.contains(_searchTerm);
  }

  List<String> _mostPopularTags(List<QueryDocumentSnapshot> docs) {
    final counts = <String, int>{};
    for (final doc in docs) {
      final tags = List<dynamic>.from(
        (doc.data() as Map<String, dynamic>)['tags'] as List? ?? [],
      );
      for (final tag in tags) {
        final key = tag.toString().toLowerCase();
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    return (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
        .map((e) => e.key)
        .toList();
  }

  void _showComposeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => _ComposeSheet(
        onAnnouncement: () {
          Navigator.pop(context);
          _showAnnouncementDialog();
        },
        onDiscussion: () {
          Navigator.pop(context);
          _showDiscussionDialog();
        },
      ),
    );
  }

  Future<void> _showAnnouncementDialog([DocumentSnapshot? existing]) async {
    final existingData = existing?.data() as Map<String, dynamic>?;
    final titleCtrl = TextEditingController(
      text: existingData?['title'] as String? ?? '',
    );
    final bodyCtrl = TextEditingController(
      text: existingData?['body'] as String? ?? '',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _PostDialog(
        title: existing == null ? 'New Announcement' : 'Edit Announcement',
        formKey: formKey,
        titleCtrl: titleCtrl,
        bodyCtrl: bodyCtrl,
        onSave: () async {
          if (!formKey.currentState!.validate()) return;
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser == null) return;
          if (existing == null) {
            await FirebaseFirestore.instance.collection(_kAnnouncements).add({
              'title': titleCtrl.text.trim(),
              'body': bodyCtrl.text.trim(),
              'authorId': currentUser.uid,
              'authorName':
                  _username ?? currentUser.email?.split('@').first ?? 'TIPian',
              'createdAt': FieldValue.serverTimestamp(),
            });
          } else {
            await FirebaseFirestore.instance
                .collection(_kAnnouncements)
                .doc(existing.id)
                .update({
                  'title': titleCtrl.text.trim(),
                  'body': bodyCtrl.text.trim(),
                });
          }
          if (!dialogContext.mounted) return;
          Navigator.of(dialogContext).pop();
        },
        onCancel: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  Future<void> _showDiscussionDialog([DocumentSnapshot? existing]) async {
    final existingData = existing?.data() as Map<String, dynamic>?;
    final titleCtrl = TextEditingController(
      text: existingData?['title'] as String? ?? '',
    );
    final bodyCtrl = TextEditingController(
      text: existingData?['body'] as String? ?? '',
    );
    final tagsCtrl = TextEditingController(
      text:
          (existingData?['tags'] as List<dynamic>?)
              ?.map((t) => t.toString())
              .join(', ') ??
          '',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _PostDialog(
        title: existing == null ? 'New Discussion' : 'Edit Discussion',
        formKey: formKey,
        titleCtrl: titleCtrl,
        bodyCtrl: bodyCtrl,
        tagsCtrl: tagsCtrl,
        onSave: () async {
          if (!formKey.currentState!.validate()) return;
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser == null) return;
          final tags = tagsCtrl.text
              .split(',')
              .map((t) => t.trim().toLowerCase())
              .where((t) => t.isNotEmpty)
              .toList();
          if (existing == null) {
            await FirebaseFirestore.instance.collection(_kDiscussions).add({
              'title': titleCtrl.text.trim(),
              'body': bodyCtrl.text.trim(),
              'tags': tags,
              'likes': 0,
              'likedBy': <String>[],
              'authorId': currentUser.uid,
              'authorName':
                  _username ?? currentUser.email?.split('@').first ?? 'TIPian',
              'createdAt': FieldValue.serverTimestamp(),
            });
          } else {
            // Only update mutable fields — Firestore rules forbid changing
            // authorId, authorName, createdAt, likes, likedBy on edit.
            await FirebaseFirestore.instance
                .collection(_kDiscussions)
                .doc(existing.id)
                .update({
                  'title': titleCtrl.text.trim(),
                  'body': bodyCtrl.text.trim(),
                  'tags': tags,
                });
          }
          if (!dialogContext.mounted) return;
          Navigator.of(dialogContext).pop();
        },
        onCancel: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      body: SafeArea(child: _buildBody()),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHomeContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 20),
          _buildSearchBar(),
          const SizedBox(height: 28),
          _buildSectionHeader('Announcements'),
          const SizedBox(height: 12),
          _buildAnnouncementsStream(),
          const SizedBox(height: 28),
          _buildSectionHeader('Top Discussions'),
          _buildDiscussionTags(),
          _buildDiscussionsStream(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 1:
        return const MapPage();
      case 3:
        return const ChatPage();
      case 4:
        return const ProfilePage();
      case 0:
      default:
        return _buildHomeContent();
    }
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello, ${_username ?? '...'}! 👋',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary(context),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'What\'s happening on campus?',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () => setState(() => _selectedIndex = 4),
          child: CircleAvatar(
            radius: 21,
            backgroundColor: _kBrand,
            child: Text(
              (_username ?? 'T').trim().isNotEmpty
                  ? (_username ?? 'T').trim()[0].toUpperCase()
                  : 'T',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow(context),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        style: TextStyle(fontSize: 14, color: AppColors.textPrimary(context)),
        decoration: InputDecoration(
          hintText: 'Search announcements and discussions…',
          hintStyle: TextStyle(
            color: AppColors.textHint(context),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.iconMuted(context),
            size: 20,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary(context),
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildAnnouncementsStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(_kAnnouncements)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(color: _kBrand)),
          );
        }
        final docs = (snapshot.data?.docs ?? [])
            .where((doc) => _matchesSearch(doc.data() as Map<String, dynamic>))
            .toList();
        if (docs.isEmpty) {
          return _EmptyState(
            icon: Icons.campaign_outlined,
            message: 'No announcements yet.',
          );
        }
        return Column(
          children: docs
              .map(
                (doc) => _AnnouncementTile(
                  id: doc.id,
                  data: doc.data() as Map<String, dynamic>,
                  currentUid: FirebaseAuth.instance.currentUser?.uid,
                  onEdit: () async {
                    final fresh = await FirebaseFirestore.instance
                        .collection(_kAnnouncements)
                        .doc(doc.id)
                        .get();
                    if (fresh.exists) _showAnnouncementDialog(fresh);
                  },
                  onDelete: () => _deleteDoc(_kAnnouncements, doc.id),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildDiscussionTags() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(_kDiscussions).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final tags = _mostPopularTags(snapshot.data!.docs);
        if (tags.isEmpty) return const SizedBox(height: 12);
        return Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _TagChip(
                  label: 'All',
                  selected: _selectedTag == null,
                  onTap: () => setState(() => _selectedTag = null),
                ),
                ...tags.map(
                  (tag) => _TagChip(
                    label: '#$tag',
                    selected: _selectedTag == tag,
                    onTap: () => setState(() => _selectedTag = tag),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDiscussionsStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(_kDiscussions)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(color: _kBrand)),
          );
        }
        final docs =
            (snapshot.data?.docs ?? []).where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              if (!_matchesSearch(data)) return false;
              if (_selectedTag == null) return true;
              final tags = List<dynamic>.from(data['tags'] as List? ?? []);
              return tags
                  .map((t) => t.toString().toLowerCase())
                  .contains(_selectedTag);
            }).toList()..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final likeDiff = ((bData['likes'] as num?) ?? 0).compareTo(
                (aData['likes'] as num?) ?? 0,
              );
              if (likeDiff != 0) return likeDiff;
              final aTs =
                  (aData['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ??
                  0;
              final bTs =
                  (bData['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ??
                  0;
              return bTs.compareTo(aTs);
            });

        if (docs.isEmpty) {
          return _EmptyState(
            icon: Icons.forum_outlined,
            message: 'No discussions yet. Be the first to post!',
          );
        }
        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final likedBy = List<String>.from(data['likedBy'] as List? ?? []);
            return _DiscussionTile(
              id: doc.id,
              data: data,
              currentUid: FirebaseAuth.instance.currentUser?.uid,
              likedBy: likedBy,
              onLike: () => _toggleLike(doc.id, likedBy),
              onEdit: () async {
                final fresh = await FirebaseFirestore.instance
                    .collection(_kDiscussions)
                    .doc(doc.id)
                    .get();
                if (fresh.exists) _showDiscussionDialog(fresh);
              },
              onDelete: () => _deleteDoc(_kDiscussions, doc.id),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildBottomNav() {
    return _AppBottomNav(
      selectedIndex: _selectedIndex,
      onTap: (i) {
        if (i == 2) {
          _showComposeSheet();
          return;
        }
        if (!mounted) return;
        setState(() => _selectedIndex = i);
      },
    );
  }
}

// =============================================================================
// Bottom nav
// =============================================================================

class _AppBottomNav extends StatelessWidget {
  const _AppBottomNav({required this.selectedIndex, required this.onTap});

  final int selectedIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    _NavItem(
      icon: Icons.home_rounded,
      outlinedIcon: Icons.home_outlined,
      label: 'Home',
    ),
    _NavItem(
      icon: Icons.map_rounded,
      outlinedIcon: Icons.map_outlined,
      label: 'Map',
    ),
    _NavItem(icon: Icons.add, outlinedIcon: Icons.add, label: ''),
    _NavItem(
      icon: Icons.chat_bubble_rounded,
      outlinedIcon: Icons.chat_bubble_outline_rounded,
      label: 'Chats',
    ),
    _NavItem(
      icon: Icons.person_rounded,
      outlinedIcon: Icons.person_outline_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bottomNav(context),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow(context),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_items.length, (i) {
              final item = _items[i];
              final isCompose = i == 2;
              final isSelected = selectedIndex == i;

              if (isCompose) {
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: Center(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kBrand, _kBrandDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _kBrand.withAlpha(115),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _kBrand.withAlpha(38)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isSelected ? item.icon : item.outlinedIcon,
                          size: 24,
                          color: isSelected
                              ? _kBrandDark
                              : AppColors.iconMuted(context),
                        ),
                      ),
                      if (item.label.isNotEmpty)
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isSelected
                                ? _kBrandDark
                                : AppColors.iconMuted(context),
                          ),
                          child: Text(item.label),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.outlinedIcon,
    required this.label,
  });
  final IconData icon;
  final IconData outlinedIcon;
  final String label;
}

// =============================================================================
// Compose sheet
// =============================================================================

class _ComposeSheet extends StatelessWidget {
  const _ComposeSheet({
    required this.onAnnouncement,
    required this.onDiscussion,
  });
  final VoidCallback onAnnouncement;
  final VoidCallback onDiscussion;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface3(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 12, 24, 32 + bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Create a post',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'What would you like to share with your campus?',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 24),
          _ComposeOption(
            icon: Icons.campaign_rounded,
            iconBg: AppColors.announcementIconBg(context),
            iconColor: _kBrandDark,
            title: 'Announcement',
            subtitle: 'Share official news or important updates',
            onTap: onAnnouncement,
          ),
          const SizedBox(height: 12),
          _ComposeOption(
            icon: Icons.forum_rounded,
            iconBg: AppColors.tagBg(context),
            iconColor: AppColors.tagText(context),
            title: 'Discussion',
            subtitle: 'Start a conversation with your TIPians',
            onTap: onDiscussion,
          ),
        ],
      ),
    );
  }
}

class _ComposeOption extends StatelessWidget {
  const _ComposeOption({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface2(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.iconMuted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Post dialog
// =============================================================================

class _PostDialog extends StatelessWidget {
  const _PostDialog({
    required this.title,
    required this.formKey,
    required this.titleCtrl,
    required this.bodyCtrl,
    this.tagsCtrl,
    required this.onSave,
    required this.onCancel,
  });
  final String title;
  final GlobalKey<FormState> formKey;
  final TextEditingController titleCtrl;
  final TextEditingController bodyCtrl;
  final TextEditingController? tagsCtrl;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface3(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 20),
              _DialogField(
                controller: titleCtrl,
                label: 'Title',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Title is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              _DialogField(
                controller: bodyCtrl,
                label: 'Body',
                minLines: 3,
                maxLines: 5,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Body is required.'
                    : null,
              ),
              if (tagsCtrl != null) ...[
                const SizedBox(height: 12),
                _DialogField(
                  controller: tagsCtrl!,
                  label: 'Tags',
                  hint: 'Separate with commas',
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary(context),
                        side: BorderSide(color: AppColors.divider(context)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kBrand,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Post',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  const _DialogField({
    required this.controller,
    required this.label,
    this.hint,
    this.minLines = 1,
    this.maxLines = 1,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int minLines;
  final int maxLines;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(fontSize: 14, color: AppColors.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.textHint(context), fontSize: 13),
        filled: true,
        fillColor: AppColors.surface2(context),
        labelStyle: TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary(context),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kBrand, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}

// =============================================================================
// Shared helpers
// =============================================================================

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _kBrand : AppColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? _kBrand : AppColors.divider(context),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _kBrand.withAlpha(77),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? Colors.white : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          children: [
            Icon(
              icon,
              size: 48,
              color: AppColors.iconMuted(context).withAlpha(100),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                color: AppColors.textSecondary(context),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Card widgets
// =============================================================================

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({
    required this.id,
    required this.data,
    required this.currentUid,
    required this.onEdit,
    required this.onDelete,
  });
  final String id;
  final Map<String, dynamic> data;
  final String? currentUid;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final authorId = data['authorId'] as String?;
    final isOwner = currentUid != null && currentUid == authorId;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow(context),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            decoration: const BoxDecoration(
              color: _kBrand,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.announcementIconBg(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: _kBrandDark,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        data['title'] as String? ?? 'Untitled',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                    if (isOwner)
                      _OptionsMenu(onEdit: onEdit, onDelete: onDelete),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  data['body'] as String? ?? '',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textBody(context),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: _kBrand.withAlpha(51),
                      child: Text(
                        ((data['authorName'] as String?) ?? 'A')
                                .trim()
                                .isNotEmpty
                            ? ((data['authorName'] as String?) ?? 'A')
                                  .trim()[0]
                                  .toUpperCase()
                            : 'A',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _kBrandDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      data['authorName'] as String? ?? 'Anonymous',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      createdAt != null ? _formatDate(createdAt) : 'Just now',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

class _DiscussionTile extends StatelessWidget {
  const _DiscussionTile({
    required this.id,
    required this.data,
    required this.currentUid,
    required this.likedBy,
    required this.onLike,
    required this.onEdit,
    required this.onDelete,
  });
  final String id;
  final Map<String, dynamic> data;
  final String? currentUid;
  final List<String> likedBy;
  final VoidCallback onLike;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final authorId = data['authorId'] as String?;
    final isOwner = currentUid != null && currentUid == authorId;
    final hasLiked = currentUid != null && likedBy.contains(currentUid);
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final tags = List<dynamic>.from(data['tags'] as List? ?? []);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow(context),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  data['title'] as String? ?? 'Untitled',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              if (isOwner) _OptionsMenu(onEdit: onEdit, onDelete: onDelete),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data['body'] as String? ?? '',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textBody(context),
              height: 1.5,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tagBg(context),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '#${tag.toString()}',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.tagText(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: AppColors.tagBg(context),
                child: Text(
                  ((data['authorName'] as String?) ?? 'A').trim().isNotEmpty
                      ? ((data['authorName'] as String?) ?? 'A')
                            .trim()[0]
                            .toUpperCase()
                      : 'A',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.tagText(context),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                data['authorName'] as String? ?? 'Anonymous',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                createdAt != null ? _formatDate(createdAt) : 'Just now',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: onLike,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: hasLiked
                        ? AppColors.likedBg(context)
                        : AppColors.unlikedBg(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        hasLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: hasLiked
                            ? Colors.red
                            : AppColors.iconMuted(context),
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${data['likes'] ?? 0}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: hasLiked
                              ? Colors.red
                              : AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

class _OptionsMenu extends StatelessWidget {
  const _OptionsMenu({required this.onEdit, required this.onDelete});
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.more_horiz_rounded,
          color: AppColors.iconMuted(context),
          size: 20,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(
            value: 'delete',
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
