const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
initializeApp();
exports.notifyPrivateMessage = onDocumentCreated({
  document: 'privateRooms/{roomId}/messages/{messageId}',
  maxInstances: 2,
}, async event => {
  const data = event.data?.data();
  if (!data || typeof data.sender !== 'string') return;
  const db = getFirestore();
  const room = await db.collection('privateRooms').doc(event.params.roomId).get();
  const members = room.data()?.members;
  if (!Array.isArray(members) || members.length !== 2 || !members.includes(data.sender)) return;
  const recipient = members.find(uid => uid !== data.sender);
  if (typeof recipient !== 'string') return;
  if (data.callId) {
    const call = await room.ref.collection('calls').doc(data.callId).get();
    if (call.data()?.status !== 'ringing') return;
  }
  const devices = await db.collection('pushTokens').where('uid', '==', recipient).limit(100).get();
  if (devices.empty) return;
  const result = await getMessaging().sendEachForMulticast({
    tokens: devices.docs.map(d => d.id),
    notification: {title: 'EchoSpot', body: data.callId ? 'New video call invitation' : 'You have a new private message'},
    android: {priority: 'high', ttl: data.callId ? 30000 : 3600000,
      notification: {tag: event.params.messageId, sound: 'default'}},
  });
  await Promise.all(result.responses.map(async (r, i) => {
    if (r.error?.code !== 'messaging/registration-token-not-registered' && r.error?.code !== 'messaging/invalid-registration-token') return;
    const ref = devices.docs[i].ref;
    await db.runTransaction(async t => {
      const current = await t.get(ref);
      if (current.data()?.uid === recipient) t.delete(ref);
    });
  }));
});
