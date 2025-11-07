import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crew_up/widgets/message_bubble.dart';
import 'package:crew_up/widgets/new_message.dart';
import 'package:intl/intl.dart';

class PrivateChatScreen extends StatefulWidget {
  const PrivateChatScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
  });

  final String otherUserId;
  final String otherUserName;

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final _currentUser = FirebaseAuth.instance.currentUser;
  String? _chatId;
  String? _senderUserName;

  @override
  void initState() {
    super.initState();
    _createOrGetChatId();
    _fetchCurrentUserProfile();
  }

  void _fetchCurrentUserProfile() async {
    if (_currentUser == null) {
      return;
    }
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(_currentUser.uid).get();
    if (userDoc.exists) {
      final userData = userDoc.data();
      setState(() {
        _senderUserName = userData!['fullName'] ?? userData['companyName'];
      });
    }
  }

  void _createOrGetChatId() async {
    final chatDoc = await FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContainsAny: [widget.otherUserId])
        .get();

    String? existingChatId;
    for (var doc in chatDoc.docs) {
      List<String> participants = List<String>.from(doc.data()['participants']);
      if (participants.contains(_currentUser!.uid) && participants.contains(widget.otherUserId)) {
        existingChatId = doc.id;
        break;
      }
    }

    if (existingChatId != null) {
      setState(() {
        _chatId = existingChatId;
      });
    } else {
      final newChatDoc = FirebaseFirestore.instance.collection('chats').doc();
      await newChatDoc.set({
        'participants': [_currentUser!.uid, widget.otherUserId],
        'lastUpdatedAt': Timestamp.now(),
        'lastMessage': '',
      });
      setState(() {
        _chatId = newChatDoc.id;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chatId == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(widget.otherUserId).snapshots(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return Text(widget.otherUserName);
            }
            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              return Text(widget.otherUserName);
            }
            
            final userData = userSnapshot.data!.data() as Map<String, dynamic>;
            final status = userData['status'] as String? ?? 'offline';
            final lastSeen = userData['lastSeen'] as Timestamp?;
            
            String statusText = status;
            if (status == 'offline' && lastSeen != null) {
              final formattedTime = DateFormat.jm().format(lastSeen.toDate());
              final formattedDate = DateFormat.yMd().format(lastSeen.toDate());
              statusText = 'last seen on $formattedDate at $formattedTime';
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.otherUserName,
                  style: Theme.of(context).appBarTheme.titleTextStyle,
                ),
                Text(
                  statusText,
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(
                    color: status == 'online' ? Colors.green : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(_chatId)
                  .collection('messages')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (ctx, AsyncSnapshot<QuerySnapshot> chatSnapshot) {
                if (chatSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!chatSnapshot.hasData || chatSnapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No messages found. Start a conversation!'));
                }
                final loadedMessages = chatSnapshot.data!.docs;
                return ListView.builder(
                  reverse: true,
                  itemCount: loadedMessages.length,
                  itemBuilder: (ctx, index) {
                    final chatMessage = loadedMessages[index].data() as Map<String, dynamic>;
                    final nextChatMessage = index + 1 < loadedMessages.length
                        ? loadedMessages[index + 1].data() as Map<String, dynamic>
                        : null;

                    final currentMessageUserId = chatMessage['senderId'];
                    final nextMessageUserId = nextChatMessage != null ? nextChatMessage['senderId'] : null;
                    final nextUserIsSame = nextMessageUserId == currentMessageUserId;

                    if (nextUserIsSame) {
                      return MessageBubble.next(
                        message: chatMessage['text'],
                        isMe: chatMessage['senderId'] == _currentUser!.uid,
                      );
                    } else {
                      return MessageBubble.first(
                        userImage: chatMessage['senderImage'],
                        username: chatMessage['senderUsername'],
                        message: chatMessage['text'],
                        isMe: chatMessage['senderId'] == _currentUser!.uid,
                      );
                    }
                  },
                );
              },
            ),
          ),
          // Typing indicator and message sender combined
          Column(
            children: [
              // The typing indicator will appear here
              StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .doc(_chatId)
                    .snapshots(),
                builder: (ctx, AsyncSnapshot<DocumentSnapshot> chatSnapshot) {
                  if (chatSnapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox.shrink();
                  }
                  final chatData = chatSnapshot.data!.data() as Map<String, dynamic>;
                  final typingUsers = chatData['typing'] as Map<String, dynamic>? ?? {};
                  final otherUserIsTyping = typingUsers[widget.otherUserId] == true;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: otherUserIsTyping ? 30 : 0,
                    child: otherUserIsTyping
                        ? Padding(
                            padding: const EdgeInsets.only(left: 16.0, bottom: 8.0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${widget.otherUserName} is typing...',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  );
                },
              ),
              if (_chatId != null && _senderUserName != null)
                NewMessage(chatId: _chatId!, onSendMessage: (String enteredMessage) {  },),
            ],
          ),
        ],
      ),
    );
  }
}