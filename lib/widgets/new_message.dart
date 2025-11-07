// in lib/widgets/new_message.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NewMessage extends StatefulWidget {
  const NewMessage({super.key, required this.chatId, required Null Function(String enteredMessage) onSendMessage});

  final String chatId;

  @override
  State<NewMessage> createState() => _NewMessageState();
}

class _NewMessageState extends State<NewMessage> {
  final _messageController = TextEditingController();
  final _currentUser = FirebaseAuth.instance.currentUser!;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onTyping);
  }

  void _onTyping() async {
    final chatDocRef = FirebaseFirestore.instance.collection('chats').doc(widget.chatId);
    await chatDocRef.set({
      'typing': {
        _currentUser.uid: _messageController.text.trim().isNotEmpty,
      }
    }, SetOptions(merge: true));
  }

  void _sendMessage() async {
    final enteredMessage = _messageController.text.trim();
    if (enteredMessage.isEmpty) {
      return;
    }

    final userData = await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser.uid)
        .get();

    _messageController.clear();

    // Clear typing status after sending
    final chatDocRef = FirebaseFirestore.instance.collection('chats').doc(widget.chatId);
    await chatDocRef.set({
      'typing': {
        _currentUser.uid: false,
      }
    }, SetOptions(merge: true));

    FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .add({
      'text': enteredMessage,
      'createdAt': Timestamp.now(),
      'senderId': _currentUser.uid,
      'senderUsername': userData.data()!['fullName'] ?? userData.data()!['companyName'],
      'senderImage': userData.data()!['imageUrl'],
    });
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTyping);
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 15, right: 1, bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              textCapitalization: TextCapitalization.sentences,
              autocorrect: true,
              enableSuggestions: true,
              decoration: const InputDecoration(labelText: 'Send a message...'),
            ),
          ),
          IconButton(
            color: Theme.of(context).colorScheme.primary,
            icon: const Icon(Icons.send),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}