import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  Timestamp,
  updateDoc,
} from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const RULES_PATH = resolve(__dirname, '../../firestore.rules');
const PROJECT_ID = 'job-hub-rules-test';

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(RULES_PATH, 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

describe('Firestore Security Rules', () => {
  describe('savedJobs/{docId}', () => {
    it('denies unauthenticated read and write', async () => {
      await testEnv.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'savedJobs/userA_job1'), {
          id: 'userA_job1',
          userId: 'userA',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        });
      });

      const unauthDb = testEnv.unauthenticatedContext().firestore();
      await assertFails(getDoc(doc(unauthDb, 'savedJobs/userA_job1')));
      await assertFails(
        setDoc(doc(unauthDb, 'savedJobs/userA_job2'), {
          id: 'userA_job2',
          userId: 'userA',
          jobId: 'job2',
          savedAt: Timestamp.now(),
        }),
      );
      await assertFails(deleteDoc(doc(unauthDb, 'savedJobs/userA_job1')));
    });

    it('allows owner to create with valid {uid}_{jobId} docId, read, and delete', async () => {
      const userADb = testEnv.authenticatedContext('userA').firestore();
      const ref = doc(userADb, 'savedJobs/userA_job1');

      await assertSucceeds(
        setDoc(ref, {
          id: 'userA_job1',
          userId: 'userA',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        }),
      );

      await assertSucceeds(getDoc(ref));
      await assertSucceeds(deleteDoc(ref));
    });

    it('denies create when docId does not match {uid}_{jobId}', async () => {
      const userADb = testEnv.authenticatedContext('userA').firestore();

      await assertFails(
        setDoc(doc(userADb, 'savedJobs/wrong_id'), {
          id: 'wrong_id',
          userId: 'userA',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        }),
      );

      await assertFails(
        setDoc(doc(userADb, 'savedJobs/userB_job1'), {
          id: 'userB_job1',
          userId: 'userA',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        }),
      );
    });

    it('denies create when userId does not match request.auth.uid', async () => {
      const userADb = testEnv.authenticatedContext('userA').firestore();

      await assertFails(
        setDoc(doc(userADb, 'savedJobs/userB_job1'), {
          id: 'userB_job1',
          userId: 'userB',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        }),
      );
    });

    it('denies update even by the owner', async () => {
      await testEnv.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'savedJobs/userA_job1'), {
          id: 'userA_job1',
          userId: 'userA',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        });
      });

      const userADb = testEnv.authenticatedContext('userA').firestore();
      await assertFails(
        updateDoc(doc(userADb, 'savedJobs/userA_job1'), {
          savedAt: Timestamp.now(),
        }),
      );
    });

    it('denies cross-user read and delete', async () => {
      await testEnv.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'savedJobs/userA_job1'), {
          id: 'userA_job1',
          userId: 'userA',
          jobId: 'job1',
          savedAt: Timestamp.now(),
        });
      });

      const userBDb = testEnv.authenticatedContext('userB').firestore();
      await assertFails(getDoc(doc(userBDb, 'savedJobs/userA_job1')));
      await assertFails(deleteDoc(doc(userBDb, 'savedJobs/userA_job1')));
    });
  });

  describe('notifications/{notificationId}', () => {
    beforeEach(async () => {
      await testEnv.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'notifications/notif1'), {
          id: 'notif1',
          userId: 'userA',
          title: 'Application Update',
          message: 'Your application was shortlisted.',
          type: 'application_status',
          isRead: false,
          createdAt: Timestamp.now(),
        });
      });
    });

    it('denies unauthenticated read and update', async () => {
      const unauthDb = testEnv.unauthenticatedContext().firestore();
      await assertFails(getDoc(doc(unauthDb, 'notifications/notif1')));
      await assertFails(
        updateDoc(doc(unauthDb, 'notifications/notif1'), { isRead: true }),
      );
    });

    it('allows owner to read and update only isRead', async () => {
      const userADb = testEnv.authenticatedContext('userA').firestore();
      const ref = doc(userADb, 'notifications/notif1');

      await assertSucceeds(getDoc(ref));
      await assertSucceeds(updateDoc(ref, { isRead: true }));
    });

    it('denies owner updating fields other than isRead', async () => {
      const userADb = testEnv.authenticatedContext('userA').firestore();
      const ref = doc(userADb, 'notifications/notif1');

      await assertFails(updateDoc(ref, { title: 'Tampered' }));
      await assertFails(
        updateDoc(ref, { isRead: true, message: 'Tampered message' }),
      );
      await assertFails(updateDoc(ref, { isRead: false }));
    });

    it('denies owner create and delete', async () => {
      const userADb = testEnv.authenticatedContext('userA').firestore();

      await assertFails(
        setDoc(doc(userADb, 'notifications/notif2'), {
          id: 'notif2',
          userId: 'userA',
          title: 'Spoofed',
          message: 'Spoofed notification',
          type: 'system',
          isRead: false,
          createdAt: Timestamp.now(),
        }),
      );
      await assertFails(deleteDoc(doc(userADb, 'notifications/notif1')));
    });

    it('denies cross-user read and update', async () => {
      const userBDb = testEnv.authenticatedContext('userB').firestore();
      const ref = doc(userBDb, 'notifications/notif1');

      await assertFails(getDoc(ref));
      await assertFails(updateDoc(ref, { isRead: true }));
    });
  });

  describe('Backend-only collections and default deny', () => {
    const backendCollections = [
      ['users', 'userA'],
      ['jobSeekerProfiles', 'userA'],
      ['employerProfiles', 'userA'],
      ['jobs', 'job1'],
      ['applications', 'job1_userA'],
      ['arbitraryCollection', 'doc1'],
    ];

    for (const [collectionName, docId] of backendCollections) {
      it(`denies direct client read and write on ${collectionName}`, async () => {
        await testEnv.withSecurityRulesDisabled(async (ctx) => {
          await setDoc(doc(ctx.firestore(), `${collectionName}/${docId}`), {
            userId: 'userA',
            ownerId: 'userA',
          });
        });

        const unauthDb = testEnv.unauthenticatedContext().firestore();
        const authDb = testEnv.authenticatedContext('userA').firestore();

        await assertFails(getDoc(doc(unauthDb, `${collectionName}/${docId}`)));
        await assertFails(
          setDoc(doc(unauthDb, `${collectionName}/${docId}_new`), {
            userId: 'userA',
          }),
        );

        await assertFails(getDoc(doc(authDb, `${collectionName}/${docId}`)));
        await assertFails(
          setDoc(doc(authDb, `${collectionName}/${docId}_new`), {
            userId: 'userA',
          }),
        );
        await assertFails(
          updateDoc(doc(authDb, `${collectionName}/${docId}`), {
            userId: 'userA',
          }),
        );
        await assertFails(
          deleteDoc(doc(authDb, `${collectionName}/${docId}`)),
        );
      });
    }
  });
});
