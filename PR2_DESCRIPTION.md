# PR2: Firestore Security Hardening for Pockets

## What Changed

### Security Rules (firestore.rules)

Completely rewrote security rules from open (`allow read, write: if true`) to comprehensive access control:

#### Helper Functions
- `isAuthenticated()` - Check if user is logged in
- `isSchoolAdmin(schoolId)` - Check if user created the school
- `isPocketAdmin(pocketId)` - Check if user is pocket admin (creator, school admin, or has admin role)
- `isPocketMember(pocketId)` - Check if user is member of pocket
- Field validation helpers for all entities (enum validation, allowed fields)

#### Schools Collection (`schools/{schoolId}`)
- **Read**: Any authenticated user (public metadata)
- **Create**: Authenticated users with validation (name, code format)
- **Update/Delete**: Only school creator (admin)

#### Pockets Collection (`pockets/{pocketId}`)
- **Read**: Only pocket members or admins
- **Create**: Authenticated users, must be school admin or school allows public creation
- **Update**: Only pocket admins, with restrictions (cannot change creator, school, status transitions)
- **Delete**: Only school admin

#### Members Subcollection (`pockets/{pocketId}/members/{memberId}`)
- **Read**: Only pocket members
- **Create**: Authenticated users (for joining), with validation
- **Update**: 
  - Members can update own data (except balance and role)
  - Admins can update any member (except balance - only via transactions)
- **Delete**: Only pocket admins

#### Transactions Subcollection (`pockets/{pocketId}/transactions/{transactionId}`)
- **Read**: Members can read own transactions, admins can read all
- **Create**: Only pocket admins OR members creating for themselves
- **Update**: Only admins can update status (to void/cancel), all other fields immutable
- **Delete**: Forbidden (transactions are immutable)

#### Invites Subcollection (`pockets/{pocketId}/invites/{inviteId}`)
- **Read**: Only pocket admins
- **Create**: Only pocket admins with validation
- **Update**: Only pocket admins (e.g., increment usedCount)
- **Delete**: Only pocket admins

### Field Validation

All entities enforce:
- **Allowed fields only** - Unknown fields are rejected
- **Required fields** - Must be present
- **Enum validation** - Role, status, type enums validated
- **Format validation** - School code, invite code, IBAN format
- **Value validation** - Amounts > 0, string lengths, etc.

### QuickSplit Rules

QuickSplit rules remain unchanged (still open for now):
- `quicksplits/{quicksplitId}` - `allow read, write: if true`
- TODO: Add proper QuickSplit security rules in future PR

### Indexes Verification

Verified that all 7 indexes from PR1 support the queries used in repositories:
- ✅ Pockets by school and status
- ✅ My pockets (by user)
- ✅ Pocket members by user
- ✅ Transactions by member
- ✅ Transactions by type
- ✅ Unpaid obligations (by user and balance)
- ✅ Invites by code

### Test Files

- `test/firestore_rules_test.dart` - Documentation tests (placeholder)
- `test/firestore_rules_emulator.md` - Guide for emulator testing with JavaScript

## How to Test Locally

### 1. Deploy Rules to Firestore
```bash
firebase deploy --only firestore:rules
```

### 2. Test with Firestore Emulator

#### Start Emulator
```bash
firebase emulators:start --only firestore
```

#### Run JavaScript Tests (if set up)
```bash
npm test test/firestore_rules.spec.js
```

#### Manual Testing Checklist
See `test/firestore_rules_emulator.md` for detailed test cases.

### 3. Manual Verification

Test these scenarios manually:

1. **Unauthorized Access**:
   - Try to read pocket as non-member → Should fail
   - Try to create invite as non-admin → Should fail
   - Try to update balance directly → Should fail

2. **Authorized Access**:
   - Read pocket as member → Should succeed
   - Create transaction as admin → Should succeed
   - Update own member data → Should succeed

3. **Field Validation**:
   - Create school with invalid code → Should fail
   - Create transaction with amount <= 0 → Should fail
   - Update transaction amount → Should fail

### 4. Verify Indexes
```bash
firebase deploy --only firestore:indexes
```

Check Firebase Console that all indexes are created and not in "Building" state.

## Known Limitations

1. **QuickSplit Rules**: Still open - not hardened yet (deferred to avoid breaking changes)

2. **Last Admin Check**: Rule-level check for preventing last admin removal is best-effort. Full check is in repository (defense-in-depth).

3. **Member Self-Promotion**: Rule prevents role change, but full validation (e.g., checking admin count) is in repository.

4. **Balance Updates**: Rules prevent direct balance changes, but atomic balance updates via transactions are handled in repository code.

5. **Invite Expiration**: Expiration check is in repository code, not in rules (rules validate format only).

6. **Emulator Tests**: Full emulator test suite requires JavaScript/TypeScript setup. Dart tests are documentation-only for now.

7. **Performance**: Some helper functions (like `isPocketAdmin`) make multiple Firestore reads. Consider caching in future if performance issues arise.

## Files Changed

### Modified Files
- `firestore.rules` - Complete rewrite with comprehensive security rules

### New Files
- `test/firestore_rules_test.dart` - Documentation tests
- `test/firestore_rules_emulator.md` - Emulator testing guide

### Unchanged Files
- `firestore.indexes.json` - Already has required indexes from PR1
- All repository code - No changes needed (rules work with existing code)

## Notes for Reviewer

1. **Rule Complexity**: Rules are comprehensive but readable. Helper functions keep logic DRY.

2. **Performance**: Some rules make multiple Firestore reads (e.g., `isPocketAdmin`). This is acceptable for security but may need optimization if performance issues arise.

3. **Field Validation**: Rules enforce field-level validation (allowed fields, enums, formats). This is defense-in-depth - repository also validates.

4. **Balance Protection**: Rules prevent direct balance changes. Balance updates only happen via transactions (handled in repository with Firestore transactions).

5. **Status Transitions**: Pocket status can only transition from "active" to "archived"/"completed", not back. This prevents accidental reactivation.

6. **Transaction Immutability**: Transactions are immutable except status can be voided by admin. This maintains audit trail.

7. **Invite Security**: Only admins can create/manage invites. Users cannot modify invite fields arbitrarily (prevents abuse).

8. **QuickSplit Compatibility**: QuickSplit rules remain open to avoid breaking existing functionality. Will be hardened in future PR.

9. **Testing**: Full emulator tests require JavaScript setup. Consider adding Dart integration tests in future PR.

10. **Index Requirements**: All queries in repositories require indexes. Indexes from PR1 are sufficient. Rules don't create indexes - they must be deployed separately.

