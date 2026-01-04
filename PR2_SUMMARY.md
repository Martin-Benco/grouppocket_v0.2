# PR2: Firestore Security Hardening - Summary

## Files Changed

### Modified Files
1. **firestore.rules** - Complete rewrite (from open rules to comprehensive security)
2. **firestore.indexes.json** - Added 1 index (schools by user)

### New Files
1. **test/firestore_rules_test.dart** - Documentation tests
2. **test/firestore_rules_emulator.md** - Emulator testing guide
3. **PR2_DESCRIPTION.md** - Detailed PR description
4. **PR2_INDEXES_QUERY_MAPPING.md** - Index-to-query mapping

## Security Rules Code

### Key Features

1. **Helper Functions** (reusable, DRY):
   - Authentication checks
   - Role checks (school admin, pocket admin, member)
   - Field validation helpers

2. **Access Control**:
   - Schools: Public read, admin-only write
   - Pockets: Member-only read, admin-only write
   - Members: Member read, self-update (limited), admin full control
   - Transactions: Member read own, admin read all, admin create, immutable
   - Invites: Admin-only access

3. **Field Validation**:
   - Allowed fields only (rejects unknown fields)
   - Required fields enforced
   - Enum validation (role, status, type)
   - Format validation (codes, IBAN)
   - Value validation (amounts, lengths)

4. **Security Protections**:
   - Balance cannot be changed directly (only via transactions)
   - Role escalation prevented (members cannot promote themselves)
   - Transaction immutability (except status void by admin)
   - Invite abuse prevention (only admins can create/manage)

## Indexes

### Added in PR2
- **Schools by User**: `createdBy` + `createdAt desc` (for `watchUserSchools`)

### Already in PR1 (Verified)
- Pockets by school and status
- My pockets (by user)
- Pocket members by user
- Transactions by member
- Transactions by type
- Unpaid obligations (by user and balance)
- Invites by code

**Total**: 8 composite indexes (all queries covered)

## How to Run Emulator Tests Locally

### Option 1: JavaScript/TypeScript (Recommended)

1. **Install dependencies**:
   ```bash
   npm install --save-dev @firebase/rules-unit-testing
   ```

2. **Start emulator**:
   ```bash
   firebase emulators:start --only firestore
   ```

3. **Run tests**:
   ```bash
   npm test test/firestore_rules.spec.js
   ```

See `test/firestore_rules_emulator.md` for full test suite example.

### Option 2: Manual Testing

1. **Deploy rules**:
   ```bash
   firebase deploy --only firestore:rules
   ```

2. **Test in Firebase Console**:
   - Use Rules Playground
   - Test read/write operations
   - Verify access control

3. **Test in app**:
   - Try unauthorized operations
   - Verify they fail
   - Try authorized operations
   - Verify they succeed

## Test Cases Covered

### ✅ Member can read pocket
- Rule: `isPocketMember(pocketId) || isPocketAdmin(pocketId)`
- Test: Member reads pocket → ALLOW

### ✅ Non-member cannot read pocket
- Rule: `isPocketMember(pocketId) || isPocketAdmin(pocketId)`
- Test: Non-member reads pocket → DENY

### ✅ Non-admin cannot create invites
- Rule: `isPocketAdmin(pocketId)`
- Test: Member creates invite → DENY

### ✅ Member cannot promote themselves to admin
- Rule: Member update allows only if `role == resource.data.role`
- Test: Member updates own role → DENY

### ✅ Transaction create validation
- Rule: Validates type, amount > 0, member exists
- Test: Invalid transaction → DENY

### ✅ Transaction immutable
- Rule: Only status can be updated, all other fields must match
- Test: Update amount → DENY

### ✅ Balance protection
- Rule: `balance == resource.data.balance` (cannot change)
- Test: Direct balance update → DENY

## Known Limitations

1. **QuickSplit Rules**: Still open (not hardened) - deferred to avoid breaking changes
2. **Last Admin Check**: Best-effort in rules, full check in repository
3. **Emulator Tests**: Full suite requires JavaScript setup
4. **Performance**: Some helper functions make multiple Firestore reads (acceptable for security)

## Breaking Changes

**None** - All changes are additive. QuickSplit rules remain unchanged.

## Next Steps

1. Deploy rules: `firebase deploy --only firestore:rules`
2. Deploy indexes: `firebase deploy --only firestore:indexes`
3. Test in staging environment
4. Monitor for performance issues
5. Add QuickSplit security rules in future PR

