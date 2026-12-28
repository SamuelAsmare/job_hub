const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createMessagingService } = require('../src/services/messaging.service');

function createStore() {
  const collections = new Map();
  function collection(name) {
    if (!collections.has(name)) collections.set(name, new Map());
    const values = collections.get(name);
    const ref = (id) => ({
      id,
      async get() {
        const value = values.get(id);
        return { id, ref: this, exists: value !== undefined, data: () => ({ ...value }) };
      },
      write(data, merge) { values.set(id, { ...(merge ? values.get(id) : {}), ...data }); },
    });
    return {
      doc(id = 'generated_' + values.size) { return ref(id); },
      where(field, _op, value) {
        return { async get() {
          const docs = [...values.entries()].filter(([, item]) => item[field] === value)
            .map(([id, item]) => ({ id, ref: ref(id), data: () => ({ ...item }) }));
          return { docs };
        } };
      },
    };
  }
  const transaction = {
    get: (ref) => ref.get(),
    set: (ref, data, options) => ref.write(data, options?.merge),
    update: (ref, data) => ref.write(data, true),
  };
  return {
    collection,
    seed: (name, id, data) => collection(name).doc(id).write(data, false),
    runTransaction: async (fn) => fn(transaction),
    batch: () => ({ update: transaction.update, commit: async () => {} }),
  };
}

test('only the owning employer can open messaging; revoke blocks both participants', async () => {
  const firestore = createStore();
  firestore.seed('jobs', 'job', { employerId: 'employer', companyName: 'Acme' });
  firestore.seed('users', 'seeker', { fullName: 'Seeker' });
  firestore.seed('applications', 'job_seeker', {
    jobId: 'job', employerId: 'employer', applicantId: 'seeker', jobTitle: 'Developer',
  });
  const service = createMessagingService({
    firestore, FieldValue: { serverTimestamp: () => new Date().toISOString() },
  });
  await assert.rejects(service.startForJob('seeker', 'job'), { status: 403 });
  await assert.rejects(service.setPermission('other', 'job_seeker', true), { status: 403 });
  await service.setPermission('employer', 'job_seeker', true);
  assert.equal((await service.startForJob('seeker', 'job')).id, 'job_seeker');
  await assert.rejects(service.getMessages('other', 'job_seeker'), { status: 403 });
  await service.sendMessage('seeker', 'job_seeker', 'Hello');
  const messages = await service.getMessages('employer', 'job_seeker');
  assert.equal(messages[0].senderId, 'seeker');
  assert.equal(messages[0].receiverId, 'employer');
  assert.equal((await service.listConversations('employer'))[0].unreadCount, 1);
  await service.setPermission('employer', 'job_seeker', false);
  assert.deepEqual(await service.listConversations('seeker'), []);
  await assert.rejects(service.sendMessage('seeker', 'job_seeker', 'Again'), { status: 403 });
  await assert.rejects(service.getMessages('employer', 'job_seeker'), { status: 403 });
});
