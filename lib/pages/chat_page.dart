import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tipian/pages/chat_conversation_screen.dart';
import 'package:tipian/core/app_colors.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  static const Color _yellow = Color(0xFFFFC50D);

  final _searchController = TextEditingController();
  String _searchTerm = '';

  String get _currentUid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearch)
      ..dispose();
    super.dispose();
  }

  void _onSearch() {
    if (!mounted) return;
    setState(() => _searchTerm = _searchController.text.trim().toLowerCase());
  }

  Future<void> _showAddContactDialog() async {
    final searchCtrl = TextEditingController();
    List<Map<String, dynamic>> results = [];
    bool isSearching = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface3(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> doSearch() async {
              final query = searchCtrl.text.trim().toLowerCase();
              if (query.isEmpty) return;
              setSheetState(() => isSearching = true);

              final snapshot = await FirebaseFirestore.instance
                  .collection('users')
                  .where('usernameLower', isGreaterThanOrEqualTo: query)
                  .where('usernameLower', isLessThan: '$query\uf8ff')
                  .limit(15)
                  .get();

              var found = snapshot.docs
                  .map(
                    (d) => {
                      'uid': d.id,
                      'username': d.data()['username'] as String? ?? d.id,
                    },
                  )
                  .where((u) => u['uid'] != _currentUid)
                  .toList();

              if (found.isEmpty) {
                final fallback = await FirebaseFirestore.instance
                    .collection('users')
                    .limit(100)
                    .get();
                found = [];
                for (final d in fallback.docs) {
                  final data = d.data();
                  final username = data['username'] as String? ?? '';
                  if (d.id == _currentUid || username.isEmpty) continue;
                  if (!username.toLowerCase().contains(query)) continue;
                  found.add({'uid': d.id, 'username': username});
                }
              }

              setSheetState(() {
                results = found;
                isSearching = false;
              });
            }

            Future<void> addContact(String uid, String username) async {
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(_currentUid)
                  .collection('contacts')
                  .doc(uid)
                  .set({
                    'uid': uid,
                    'username': username,
                    'addedAt': FieldValue.serverTimestamp(),
                  });

              if (!sheetContext.mounted) return;
              Navigator.of(sheetContext).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$username added to contacts.'),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom:
                    MediaQuery.of(context).viewInsets.bottom +
                    MediaQuery.of(context).padding.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add Contact',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Search TIPians by username',
                    style: TextStyle(
                      color: AppColors.textSecondary(context),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => doSearch(),
                    style: TextStyle(color: AppColors.textPrimary(context)),
                    decoration: InputDecoration(
                      hintText: 'Username…',
                      hintStyle: TextStyle(color: AppColors.textHint(context)),
                      filled: true,
                      fillColor: AppColors.surface2(context),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: AppColors.iconMuted(context),
                      ),
                      suffixIcon: isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (results.isEmpty && !isSearching)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          searchCtrl.text.trim().isEmpty
                              ? 'Type a username and press Search'
                              : 'No users found.',
                          style: TextStyle(
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: results.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: AppColors.divider(context),
                        ),
                        itemBuilder: (_, i) {
                          final u = results[i];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _yellow,
                              child: Text(
                                (u['username'] as String).isNotEmpty
                                    ? (u['username'] as String)[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              u['username'] as String,
                              style: TextStyle(
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            trailing: TextButton(
                              onPressed: () => addContact(
                                u['uid'] as String,
                                u['username'] as String,
                              ),
                              child: const Text('Add'),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _yellow,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: doSearch,
                      child: const Text('Search'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openChat(ChatContact contact) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatConversationScreen(contact: contact),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildSearchBar(),
            Expanded(child: _buildContactList()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddContactDialog,
        backgroundColor: _yellow,
        foregroundColor: Colors.white,
        tooltip: 'Add contact',
        child: const Icon(Icons.person_add_rounded),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        'Chats',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary(context),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.searchFill(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: TextField(
          controller: _searchController,
          style: TextStyle(color: AppColors.textPrimary(context)),
          decoration: InputDecoration(
            hintText: 'Search contacts…',
            hintStyle: TextStyle(color: AppColors.textHint(context)),
            prefixIcon: Icon(Icons.search, color: AppColors.iconMuted(context)),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUid)
          .collection('contacts')
          .orderBy('addedAt', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        final filtered = _searchTerm.isEmpty
            ? docs
            : docs.where((d) {
                final username =
                    ((d.data() as Map<String, dynamic>)['username']
                        as String? ??
                    '');
                return username.toLowerCase().contains(_searchTerm);
              }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  docs.isEmpty
                      ? Icons.people_outline_rounded
                      : Icons.search_off_rounded,
                  size: 64,
                  color: AppColors.iconMuted(context).withAlpha(80),
                ),
                const SizedBox(height: 16),
                Text(
                  docs.isEmpty
                      ? 'No contacts yet.\nTap + to add a TIPian!'
                      : 'No contacts match your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary(context),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, __) => Divider(
            height: 1,
            indent: 72,
            endIndent: 16,
            color: AppColors.divider(context),
          ),
          itemBuilder: (_, i) {
            final data = filtered[i].data() as Map<String, dynamic>;
            final uid = data['uid'] as String? ?? filtered[i].id;
            final username = data['username'] as String? ?? uid;
            final contact = ChatContact(uid: uid, username: username);
            return _ContactTile(
              contact: contact,
              currentUid: _currentUid,
              onTap: () => _openChat(contact),
            );
          },
        );
      },
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.contact,
    required this.currentUid,
    required this.onTap,
  });

  final ChatContact contact;
  final String currentUid;
  final VoidCallback onTap;

  String get _conversationId {
    final ids = [currentUid, contact.uid]..sort();
    return ids.join('_');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .doc(_conversationId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final lastMessage = data?['lastMessage'] as String?;
        final lastAt = (data?['lastMessageAt'] as Timestamp?)?.toDate();
        final unread = (data?['unread_$currentUid'] as num?)?.toInt() ?? 0;

        return ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFFFC50D),
            child: Text(
              contact.username.isNotEmpty
                  ? contact.username[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          title: Text(
            contact.username,
            style: TextStyle(
              fontWeight: unread > 0 ? FontWeight.bold : FontWeight.w500,
              color: AppColors.textPrimary(context),
            ),
          ),
          subtitle: lastMessage != null
              ? Text(
                  lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: unread > 0
                        ? AppColors.textPrimary(context)
                        : AppColors.textSecondary(context),
                    fontWeight: unread > 0
                        ? FontWeight.w500
                        : FontWeight.normal,
                  ),
                )
              : Text(
                  'No messages yet',
                  style: TextStyle(color: AppColors.textSecondary(context)),
                ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (lastAt != null)
                Text(
                  _formatDate(lastAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: unread > 0
                        ? const Color(0xFFFFC50D)
                        : AppColors.textSecondary(context),
                  ),
                ),
              const SizedBox(height: 4),
              if (unread > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFC50D),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unread > 99 ? '99+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final m = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $period';
    }
    return '${dt.month}/${dt.day}';
  }
}
