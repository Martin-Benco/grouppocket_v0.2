# PR1: Data Models and Firestore Setup for Pockets

## What Changed

### New Models (lib/models/)
- **School** (`school.dart`): School entity with settings
- **PocketData** (`pocket_data.dart`): Pocket entity (renamed from existing `Pocket` to avoid conflict)
- **PocketMember** (`pocket_member.dart`): Member entity with role enum
- **PocketTransaction** (`pocket_transaction.dart`): Transaction entity with type enum (contribution/obligation)
- **Invite** (`invite.dart`): Invite entity with expiration and usage limits

All models include:
- `fromMap()` factory for Firestore deserialization
- `toMap()` method for Firestore serialization
- `copyWith()` for immutable updates
- Proper enum handling for status/role/type fields

### New Repositories (lib/repositories/)
- **SchoolRepository**: 
  - `createSchool()` - Create school with validation
  - `getSchool()` - Get school by ID
  - `watchUserSchools()` - Stream user's schools
  - `isSchoolAdmin()` - Verify school admin role
  - `updateSchool()` - Update school

- **PocketRepository**:
  - `createPocket()` - Create pocket with validation
  - `getPocket()` - Get pocket by ID
  - `listMyPockets()` - Stream user's pockets
  - `listSchoolPockets()` - Stream school's pockets
  - `updatePocket()` / `archivePocket()` - Update/archive pocket
  - `addPocketMember()` - Add member with duplicate check (userId/email)
  - `listPocketMembers()` - Stream pocket members
  - `updatePocketMember()` / `removePocketMember()` - Update/remove member (with last admin check)
  - `addTransaction()` - Create transaction with atomic balance update (Firestore transaction)
  - `streamTransactions()` - Stream transactions with optional filters
  - `createInvite()` - Create invite with unique code generation
  - `joinPocketByInvite()` - Join pocket via invite code with validation

### Validation Utilities (lib/utils/)
- **PocketValidators**: Pure Dart validation functions
  - Field validators (required, length, email, IBAN, amount)
  - Entity validators (School, Pocket, Member, Transaction)
  - Returns Map<String, String>? with field-specific errors

### Firestore Indexes (firestore.indexes.json)
Added 7 composite indexes for:
- Pockets by school and status
- My pockets (by user)
- Pocket members by user
- Transactions by member
- Transactions by type
- Unpaid obligations (by user and balance)
- Invites by code

### Unit Tests (test/)
- Model serialization tests for all 5 models
- Validation utility tests
- Tests cover fromMap/toMap, enum parsing, edge cases

## How to Test Locally

### 1. Run Unit Tests
```bash
flutter test
```

Expected: All tests pass (models and validators)

### 2. Verify Firestore Indexes
```bash
firebase deploy --only firestore:indexes
```

Or manually check in Firebase Console that all 7 indexes are created.

### 3. Manual Repository Testing (Optional)
Create a simple test script or use Flutter DevTools to test:
- Create a school
- Create a pocket
- Add members
- Create transactions
- Verify balance updates atomically

### 4. Check for Linter Errors
```bash
flutter analyze
```

Expected: No errors

## Known Limitations (Deferred to PR2)

1. **Security Rules**: Not implemented yet - Firestore rules remain open (`allow read, write: if true`). Will be added in PR2.

2. **Repository Error Handling**: Basic error handling with print statements. Full error types and user-friendly messages deferred to PR2.

3. **Offline Support**: No explicit offline write handling. Firestore handles this automatically, but conflict resolution logic deferred.

4. **PayMe Link Generation**: Referenced but not integrated. Existing `_handlePayMeForYou()` in `quicksplit_screen.dart` will be reused in PR3.

5. **UI Integration**: No UI screens yet. Repositories are ready for Provider/AppState integration in PR3.

6. **Pagination**: No pagination for large lists (members, transactions). Will be added if needed in future PRs.

7. **Soft Delete**: Pocket deletion uses hard delete. Soft delete with `status: "deleted"` can be added later if needed.

## Files Changed

### New Files
- `lib/models/school.dart`
- `lib/models/pocket_data.dart`
- `lib/models/pocket_member.dart`
- `lib/models/pocket_transaction.dart`
- `lib/models/invite.dart`
- `lib/repositories/school_repository.dart`
- `lib/repositories/pocket_repository.dart`
- `lib/utils/pocket_validators.dart`
- `test/models/school_test.dart`
- `test/models/pocket_data_test.dart`
- `test/models/pocket_member_test.dart`
- `test/models/pocket_transaction_test.dart`
- `test/models/invite_test.dart`
- `test/utils/pocket_validators_test.dart`

### Modified Files
- `firestore.indexes.json` - Added 7 composite indexes

### Unchanged Files
- `lib/models/pocket.dart` - Existing UI model kept separate (no breaking changes)
- `lib/services/firebase_service.dart` - QuickSplit methods unchanged
- `lib/providers/app_state.dart` - QuickSplit state unchanged

## Notes for Reviewer

1. **Naming**: `PocketData` vs `Pocket` - Existing `Pocket` model in `lib/models/pocket.dart` is UI-only. New `PocketData` is Firestore model. Consider renaming in future if needed.

2. **Repository Pattern**: New pattern not used in existing codebase. Existing code uses `FirebaseService` directly. Repositories provide better testability and separation of concerns.

3. **Validation**: Client-side validation is best-effort. Security rules (PR2) are primary defense. Validation prevents obvious errors and improves UX.

4. **Balance Updates**: Uses Firestore transactions for atomicity. Retry logic not implemented (Firestore handles retries automatically).

5. **Duplicate Check**: Best-effort client-side check. Race conditions possible with concurrent requests. Security rules should prevent duplicates.

6. **Enum Serialization**: Enums stored as strings in Firestore (e.g., "active", "member", "contribution"). Parsed back to enums in fromMap().

7. **Timestamps**: Uses `DateTime` in models, `Timestamp` in Firestore. Conversion handled in toMap()/fromMap().

8. **Error Handling**: Basic with print statements. Consider custom exception types in PR2.

9. **Testing**: Unit tests cover models and validators. Repository tests would require Firestore emulator (deferred to integration tests in PR2/PR3).

10. **Indexes**: All indexes required for queries in repositories. Must be deployed before using repositories in production.

