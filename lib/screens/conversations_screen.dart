import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crew_up/screens/private_chat_screen.dart';
import 'package:intl/intl.dart';
import 'package:crew_up/widgets/user_tile.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(child: Text('Please log in to see your chats.'));
    }

    final currentUserId = currentUser.uid;

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .where('participants', arrayContains: currentUserId)
          .snapshots(),
      builder: (ctx, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('You have no active chats.'));
        }

        final conversations = snapshot.data!.docs;

        return ListView.builder(
          itemCount: conversations.length,
          itemBuilder: (ctx, index) {
            final conversationData = conversations[index].data() as Map<String, dynamic>;
            final participants = List<String>.from(conversationData['participants']);
            final otherUserId = participants.firstWhere((id) => id != currentUserId);

            return FutureBuilder(
              future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
              builder: (ctx, AsyncSnapshot<DocumentSnapshot> userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const UserTile(
                    userName: 'Loading...',
                    subtitleText: '',
                  );
                }
                if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                  return const UserTile(
                    userName: 'User Not Found',
                    subtitleText: '',
                  );
                }

                final otherUserData = userSnapshot.data!.data() as Map<String, dynamic>;
                final otherUserName = otherUserData['fullName'] ?? otherUserData['companyName'];
                final imageUrl = otherUserData['imageUrl'];

                final lastMessage = conversationData['lastMessage'] ?? 'Start a conversation';
                final lastUpdatedAt = conversationData['lastUpdatedAt'] as Timestamp?;
                final lastMessageTime = lastUpdatedAt != null
                    ? DateFormat('h:mm a').format(lastUpdatedAt.toDate())
                    : '';

                return UserTile(
                  userName: otherUserName,
                  subtitleText: lastMessage,
                  trailing: Text(lastMessageTime),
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
                  imageUrl: imageUrl,
                );
              },
            );
          },
        );
      },
    );
  }
}