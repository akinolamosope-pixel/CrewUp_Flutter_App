import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crew_up/screens/private_chat_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _currentUser = FirebaseAuth.instance.currentUser!;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
      ),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('participants', arrayContains: _currentUser.uid)
            .snapshots(),
        builder: (ctx, AsyncSnapshot<QuerySnapshot> chatSnapshot) {
          if (chatSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (chatSnapshot.hasError) {
            return const Center(child: Text('An error occurred.'));
          }
          if (!chatSnapshot.hasData || chatSnapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No chats found.'));
          }

          final chatDocs = chatSnapshot.data!.docs;

          return ListView.builder(
            itemCount: chatDocs.length,
            itemBuilder: (ctx, index) {
              final chatData = chatDocs[index].data() as Map<String, dynamic>;
              final participants = List<String>.from(chatData['participants']);
              final otherUserId = participants.firstWhere((id) => id != _currentUser.uid);

              return FutureBuilder(
                future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
                builder: (ctx, AsyncSnapshot<DocumentSnapshot> userSnapshot) {
                  if (userSnapshot.connectionState == ConnectionState.waiting) {
                    return const ListTile(title: Text('Loading...'));
                  }
                  if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                    return const ListTile(title: Text('User not found'));
                  }

                  final otherUserData = userSnapshot.data!.data() as Map<String, dynamic>;
                  final otherUserName = otherUserData['fullName'] ?? otherUserData['companyName'];

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage: otherUserData['imageUrl'] != null
                          ? NetworkImage(otherUserData['imageUrl'])
                          : const AssetImage('assets/images/user_avatar.png') as ImageProvider,
                    ),
                    title: Text(otherUserName),
                    subtitle: Text(chatData['lastMessage']),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (ctx) => PrivateChatScreen(
                            otherUserId: otherUserId,
                            otherUserName: otherUserName,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}