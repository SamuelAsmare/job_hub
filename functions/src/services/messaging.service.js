const { admin, firestore: defaultFirestore } = require('../config/firebase');
const { HttpError } = require('../middleware/error.middleware');

function createMessagingService({ firestore = defaultFirestore, FieldValue = admin.firestore.FieldValue } = {}) {
  const fail = (status, code, message) => { throw new HttpError(status, code, message); };
  const validId = (id) => {
    if (typeof id !== 'string' || !id || id.length > 500 || id.includes('/')) {
      fail(400, 'INVALID_ID', 'A valid ID is required.');
    }
    return id;
  };
  const iso = (value) => {
    if (!value) return null;
    if (typeof value.toDate === 'function') return value.toDate().toISOString();
    if (value instanceof Date) return value.toISOString();
    return value;
  };
  const conversationJson = (id, data) => ({
    id,
    participantOneId: data.participantOneId,
    participantTwoId: data.participantTwoId,
    participantOneName: data.participantOneName,
    participantTwoName: data.participantTwoName,
    lastMessage: data.lastMessage ?? null,
    lastMessageAt: iso(data.lastMessageAt),
    unreadCount: data.unreadCount ?? 0,
  });
  const messageJson = (id, data) => ({ ...data, id, sentAt: iso(data.sentAt) });
  const appRef = (id) => firestore.collection('applications').doc(validId(id));
  const conversationRef = (id) => firestore.collection('conversations').doc(validId(id));

  async function requireConversation(uid, id, transaction) {
    const ref = conversationRef(id);
    const read = (r) => transaction ? transaction.get(r) : r.get();
    const [conversation, application] = await Promise.all([read(ref), read(appRef(id))]);
    if (!conversation.exists || !application.exists) fail(404, 'NOT_FOUND', 'Conversation not found.');
    const data = conversation.data();
    if (uid !== data.participantOneId && uid !== data.participantTwoId) {
      fail(403, 'FORBIDDEN', 'You do not have access to this conversation.');
    }
    if (application.data().messagingEnabled !== true || data.enabled !== true) {
      fail(403, 'MESSAGING_DISABLED', 'The employer has not enabled messaging for this application.');
    }
    return { ref, data };
  }

  return {
    async setPermission(uid, applicationId, enabled) {
      if (typeof enabled !== 'boolean') fail(400, 'VALIDATION_ERROR', 'enabled must be a boolean.');
      const applicationRef = appRef(applicationId);
      return firestore.runTransaction(async (transaction) => {
        const application = await transaction.get(applicationRef);
        if (!application.exists) fail(404, 'NOT_FOUND', 'Application not found.');
        const data = application.data();
        const job = await transaction.get(firestore.collection('jobs').doc(validId(data.jobId)));
        if (!job.exists || data.employerId !== uid || job.data().employerId !== uid) {
          fail(403, 'FORBIDDEN', 'Only the owning employer can change messaging permission.');
        }
        const seeker = await transaction.get(firestore.collection('users').doc(validId(data.applicantId)));
        const now = FieldValue.serverTimestamp();
        transaction.update(applicationRef, { messagingEnabled: enabled, updatedAt: now });
        transaction.set(conversationRef(applicationId), {
          participantOneId: uid,
          participantTwoId: data.applicantId,
          participantOneName: job.data().companyName || 'Employer',
          participantTwoName: seeker.exists ? seeker.data().fullName || 'Job seeker' : 'Job seeker',
          enabled,
        }, { merge: true });
        if (enabled && data.messagingEnabled !== true) {
          const notification = firestore.collection('notifications').doc('messaging_' + applicationId);
          transaction.set(notification, {
            id: notification.id, userId: data.applicantId, title: 'Messaging enabled',
            message: 'The employer enabled messaging for ' + (data.jobTitle || 'your application') + '.',
            type: 'application_status', isRead: false, createdAt: now,
          }, { merge: true });
        }
        return { enabled };
      });
    },

    async startForJob(uid, jobId) {
      const id = validId(jobId) + '_' + validId(uid);
      const application = await appRef(id).get();
      if (!application.exists || application.data().messagingEnabled !== true) {
        fail(403, 'MESSAGING_DISABLED', 'The employer has not enabled messaging for this application.');
      }
      const { data } = await requireConversation(uid, id);
      if (data.participantTwoId !== uid) fail(403, 'FORBIDDEN', 'Access denied.');
      return conversationJson(id, data);
    },

    async listConversations(uid) {
      const collection = firestore.collection('conversations');
      const [one, two] = await Promise.all([
        collection.where('participantOneId', '==', uid).get(),
        collection.where('participantTwoId', '==', uid).get(),
      ]);
      const unread = await firestore.collection('messages').where('receiverId', '==', uid).get();
      const counts = new Map();
      for (const doc of unread.docs) {
        const message = doc.data();
        if (message.isRead !== true) counts.set(message.conversationId, (counts.get(message.conversationId) || 0) + 1);
      }
      const docs = [...one.docs, ...two.docs].filter((doc) => doc.data().enabled === true);
      return docs.map((doc) => conversationJson(doc.id, { ...doc.data(), unreadCount: counts.get(doc.id) || 0 }))
        .sort((a, b) => (b.lastMessageAt || '').localeCompare(a.lastMessageAt || ''));
    },

    async getMessages(uid, id) {
      await requireConversation(uid, id);
      const snapshot = await firestore.collection('messages').where('conversationId', '==', id).get();
      return snapshot.docs.map((doc) => messageJson(doc.id, doc.data()))
        .sort((a, b) => a.sentAt.localeCompare(b.sentAt));
    },

    async sendMessage(uid, id, content) {
      if (typeof content !== 'string' || !content.trim() || content.trim().length > 3000) {
        fail(422, 'VALIDATION_ERROR', 'Message must contain 1 to 3000 characters.');
      }
      return firestore.runTransaction(async (transaction) => {
        const { ref, data } = await requireConversation(uid, id, transaction);
        const receiverId = data.participantOneId === uid ? data.participantTwoId : data.participantOneId;
        const message = firestore.collection('messages').doc();
        const sentAt = FieldValue.serverTimestamp();
        transaction.set(message, {
          conversationId: id, senderId: uid, receiverId, content: content.trim(), sentAt,
          type: 'text', isRead: false,
        });
        transaction.update(ref, { lastMessage: content.trim(), lastMessageAt: sentAt });
        const notification = firestore.collection('notifications').doc();
        transaction.set(notification, {
          id: notification.id, userId: receiverId, title: 'New message',
          message: 'You received a new message.', type: 'message',
          isRead: false, createdAt: sentAt,
        });
        return { id: message.id };
      });
    },

    async markRead(uid, id) {
      await requireConversation(uid, id);
      const snapshot = await firestore.collection('messages').where('conversationId', '==', id).get();
      const batch = firestore.batch();
      for (const doc of snapshot.docs) {
        if (doc.data().receiverId === uid && doc.data().isRead !== true) {
          batch.update(doc.ref, { isRead: true });
        }
      }
      await batch.commit();
      return { ok: true };
    },
  };
}

module.exports = { createMessagingService };
