// in functions/index.js

const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendNotificationOnMessage = functions.firestore
  .document('chats/{chatId}/messages/{messageId}')
  .onCreate(async (snapshot, context) => {
    const message = snapshot.data();
    const senderId = message.senderId;
    const chatId = context.params.chatId;

    // Get the participants of the chat
    const chatDoc = await admin.firestore().collection('chats').doc(chatId).get();
    const participants = chatDoc.data().participants;

    // Find the recipient's ID
    const recipientId = participants.find(id => id !== senderId);

    // Get the recipient's FCM token
    const recipientDoc = await admin.firestore().collection('users').doc(recipientId).get();
    const recipientToken = recipientDoc.data().fcmToken;

    if (!recipientToken) {
      console.log('Recipient does not have a device token.');
      return null;
    }

    // Get the sender's username
    const senderDoc = await admin.firestore().collection('users').doc(senderId).get();
    const senderUsername = senderDoc.data().fullName || senderDoc.data().companyName;

    const payload = {
      notification: {
        title: senderUsername,
        body: message.text,
      },
    };

    // Send the notification
    return admin.messaging().sendToDevice(recipientToken, payload);
  });