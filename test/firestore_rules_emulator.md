# Firestore Security Rules - Emulator Testing Guide

## Prerequisites

1. Install Firebase CLI:
   ```bash
   npm install -g firebase-tools
   ```

2. Login to Firebase:
   ```bash
   firebase login
   ```

3. Initialize emulators (if not already done):
   ```bash
   firebase init emulators
   # Select Firestore emulator
   ```

## Running Emulator Tests

### 1. Start Firestore Emulator
```bash
firebase emulators:start --only firestore
```

The emulator will start on `http://localhost:8080` (default).

### 2. Run Rule Tests

Create a test file `test/firestore_rules.spec.js`:

```javascript
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { setLogLevel } = require('firebase/firestore');

let testEnv;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'test-project',
    firestore: {
      rules: fs.readFileSync('firestore.rules', 'utf8'),
    },
  });
});

afterAll(async () => {
  await testEnv.cleanup();
});

describe('Pockets Security Rules', () => {
  let alice, bob, admin;

  beforeAll(async () => {
    // Create test users
    alice = testEnv.authenticatedContext('alice');
    bob = testEnv.authenticatedContext('bob');
    admin = testEnv.authenticatedContext('admin');
  });

  describe('Schools', () => {
    it('allows authenticated user to read school', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore().collection('schools').doc('school1').set({
          name: 'Test School',
          code: 'TEST001',
          createdBy: 'admin',
          createdAt: new Date(),
          updatedAt: new Date(),
        });
      });

      await assertSucceeds(
        alice.firestore().collection('schools').doc('school1').get()
      );
    });

    it('allows school admin to update school', async () => {
      await assertSucceeds(
        admin.firestore().collection('schools').doc('school1').update({
          name: 'Updated School',
          updatedAt: new Date(),
        })
      );
    });

    it('denies non-admin to update school', async () => {
      await assertFails(
        alice.firestore().collection('schools').doc('school1').update({
          name: 'Hacked School',
        })
      );
    });
  });

  describe('Pockets', () => {
    beforeEach(async () => {
      // Setup: Create school and pocket
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore().collection('schools').doc('school1').set({
          name: 'Test School',
          code: 'TEST001',
          createdBy: 'admin',
          createdAt: new Date(),
          updatedAt: new Date(),
        });

        await context.firestore().collection('pockets').doc('pocket1').set({
          schoolId: 'school1',
          title: 'Test Pocket',
          createdBy: 'admin',
          status: 'active',
          createdAt: new Date(),
          updatedAt: new Date(),
        });

        // Add alice as member
        await context.firestore()
          .collection('pockets').doc('pocket1')
          .collection('members').doc('alice').set({
            pocketId: 'pocket1',
            userId: 'alice',
            name: 'Alice',
            role: 'member',
            balance: 0.0,
            joinedAt: new Date(),
            updatedAt: new Date(),
          });
      });
    });

    it('allows member to read pocket', async () => {
      await assertSucceeds(
        alice.firestore().collection('pockets').doc('pocket1').get()
      );
    });

    it('denies non-member to read pocket', async () => {
      await assertFails(
        bob.firestore().collection('pockets').doc('pocket1').get()
      );
    });
  });

  describe('Members', () => {
    it('allows member to update own data (except balance and role)', async () => {
      await assertSucceeds(
        alice.firestore()
          .collection('pockets').doc('pocket1')
          .collection('members').doc('alice')
          .update({
            name: 'Alice Updated',
            updatedAt: new Date(),
          })
      );
    });

    it('denies member to change own balance', async () => {
      await assertFails(
        alice.firestore()
          .collection('pockets').doc('pocket1')
          .collection('members').doc('alice')
          .update({
            balance: 100.0, // Trying to cheat
          })
      );
    });

    it('denies member to promote themselves to admin', async () => {
      await assertFails(
        alice.firestore()
          .collection('pockets').doc('pocket1')
          .collection('members').doc('alice')
          .update({
            role: 'admin', // Trying to escalate
          })
      );
    });
  });

  describe('Transactions', () => {
    it('allows admin to create transaction', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        // Setup: Make admin a member with admin role
        await context.firestore()
          .collection('pockets').doc('pocket1')
          .collection('members').doc('admin').set({
            pocketId: 'pocket1',
            userId: 'admin',
            name: 'Admin',
            role: 'admin',
            balance: 0.0,
            joinedAt: new Date(),
            updatedAt: new Date(),
          });
      });

      await assertSucceeds(
        admin.firestore()
          .collection('pockets').doc('pocket1')
          .collection('transactions').add({
            pocketId: 'pocket1',
            memberId: 'alice',
            type: 'obligation',
            amount: 50.0,
            createdBy: 'admin',
            status: 'confirmed',
            createdAt: new Date(),
          })
      );
    });

    it('denies member to create transaction for others', async () => {
      await assertFails(
        alice.firestore()
          .collection('pockets').doc('pocket1')
          .collection('transactions').add({
            pocketId: 'pocket1',
            memberId: 'bob', // Trying to create for someone else
            type: 'obligation',
            amount: 50.0,
            createdBy: 'alice',
            status: 'confirmed',
            createdAt: new Date(),
          })
      );
    });

    it('denies update of transaction amount', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore()
          .collection('pockets').doc('pocket1')
          .collection('transactions').doc('tx1').set({
            pocketId: 'pocket1',
            memberId: 'alice',
            type: 'obligation',
            amount: 50.0,
            createdBy: 'admin',
            status: 'confirmed',
            createdAt: new Date(),
          });
      });

      await assertFails(
        admin.firestore()
          .collection('pockets').doc('pocket1')
          .collection('transactions').doc('tx1')
          .update({
            amount: 100.0, // Trying to change amount
          })
      );
    });

    it('allows admin to update transaction status', async () => {
      await assertSucceeds(
        admin.firestore()
          .collection('pockets').doc('pocket1')
          .collection('transactions').doc('tx1')
          .update({
            status: 'cancelled', // Void transaction
          })
      );
    });
  });

  describe('Invites', () => {
    it('allows admin to create invite', async () => {
      await assertSucceeds(
        admin.firestore()
          .collection('pockets').doc('pocket1')
          .collection('invites').add({
            pocketId: 'pocket1',
            code: 'ABC123',
            createdBy: 'admin',
            usedCount: 0,
            createdAt: new Date(),
          })
      );
    });

    it('denies non-admin to create invite', async () => {
      await assertFails(
        alice.firestore()
          .collection('pockets').doc('pocket1')
          .collection('invites').add({
            pocketId: 'pocket1',
            code: 'XYZ789',
            createdBy: 'alice',
            usedCount: 0,
            createdAt: new Date(),
          })
      );
    });
  });
});
```

### 3. Run Tests
```bash
npm test test/firestore_rules.spec.js
```

## Manual Testing Checklist

1. **School Access**:
   - [ ] Authenticated user can read any school
   - [ ] Only school creator can update/delete school
   - [ ] School code validation works

2. **Pocket Access**:
   - [ ] Only members can read pocket
   - [ ] Only school admin can create pocket
   - [ ] Only pocket admin can update pocket
   - [ ] Status transitions are restricted

3. **Member Access**:
   - [ ] Members can read member list
   - [ ] Members can update own data (except balance/role)
   - [ ] Admins can update any member
   - [ ] Balance cannot be changed directly

4. **Transaction Access**:
   - [ ] Members can read own transactions
   - [ ] Admins can read all transactions
   - [ ] Only admins can create transactions (or members for themselves)
   - [ ] Transactions are immutable (except status)

5. **Invite Access**:
   - [ ] Only admins can read/create/update invites
   - [ ] Invite code validation works

## Notes

- These tests require JavaScript/TypeScript environment
- For Dart/Flutter projects, consider using `firebase_dart` or writing integration tests
- Emulator tests are more comprehensive than unit tests for security rules

