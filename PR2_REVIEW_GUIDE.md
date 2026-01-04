# PR2 Review Guide: Firestore Security Hardening

## Quick Summary

**What**: Implemented comprehensive Firestore security rules for Pockets domain  
**Why**: Replace open rules (`allow read, write: if true`) with proper access control  
**Impact**: No breaking changes to QuickSplit; all changes are additive

---

## Files Changed

### Modified
1. **firestore.rules** (292 lines)
   - Before: Open rules for testing
   - After: Comprehensive security with helper functions, field validation, access control

2. **firestore.indexes.json**
   - Added: 1 index (schools by user)
   - Total: 8 indexes (7 from PR1 + 1 new)

### New
1. **test/firestore_rules_test.dart** - Documentation tests
2. **test/firestore_rules_emulator.md** - Emulator testing guide
3. **PR2_DESCRIPTION.md** - Detailed PR description
4. **PR2_INDEXES_QUERY_MAPPING.md** - Index-to-query mapping
5. **PR2_SUMMARY.md** - Executive summary
6. **PR2_REVIEW_GUIDE.md** - This file

---

## Security Rules Architecture

### Helper Functions (Lines 5-95)
Reusable functions for:
- Authentication checks
- Role checks (school admin, pocket admin, member)
- Field validation (enums, formats, allowed fields)

**Key Helpers**:
- `isAuthenticated()` - User logged in
- `isSchoolAdmin(schoolId)` - User created school
- `isPocketAdmin(pocketId)` - User is pocket admin (creator, school admin, or has admin role)
- `isPocketMember(pocketId)` - User is member of pocket
- `isValidRole()`, `isValidPocketStatus()`, etc. - Enum validation
- `hasValid*Fields()` - Field whitelist validation

### Access Control Matrix

| Entity | Read | Create | Update | Delete |
|--------|------|--------|--------|--------|
| **Schools** | All authenticated | All authenticated | School admin only | School admin only |
| **Pockets** | Members only | School admin | Pocket admin | School admin |
| **Members** | Members only | All (join) | Self (limited) or Admin | Admin only |
| **Transactions** | Own or Admin | Admin or Self | Admin (status only) | Forbidden |
| **Invites** | Admin only | Admin only | Admin only | Admin only |

### Field Validation

All entities enforce:
- ✅ **Allowed fields only** - Unknown fields rejected
- ✅ **Required fields** - Must be present
- ✅ **Enum validation** - Role, status, type enums
- ✅ **Format validation** - Codes, IBAN format
- ✅ **Value validation** - Amounts > 0, string lengths

### Security Protections

1. **Balance Protection**: Cannot change `balance` directly (only via transactions)
2. **Role Escalation**: Members cannot promote themselves to admin
3. **Transaction Immutability**: Transactions immutable except status (admin can void)
4. **Invite Abuse**: Only admins can create/manage invites
5. **Status Transitions**: Pocket status can only go active → archived/completed (not back)

---

## Code Snippets

### Key Rule: Pocket Read Access
```javascript
match /pockets/{pocketId} {
  allow read: if isPocketMember(pocketId) || isPocketAdmin(pocketId);
}
```

### Key Rule: Transaction Immutability
```javascript
match /transactions/{transactionId} {
  allow update: if isPocketAdmin(pocketId) &&
                  // Only status can be changed
                  request.resource.data.pocketId == resource.data.pocketId &&
                  request.resource.data.memberId == resource.data.memberId &&
                  request.resource.data.type == resource.data.type &&
                  request.resource.data.amount == resource.data.amount &&
                  // ... all other fields must match
                  isValidTransactionStatus(request.resource.data.status);
  
  allow delete: if false; // Transactions are immutable
}
```

### Key Rule: Balance Protection
```javascript
match /members/{memberId} {
  allow update: if (request.auth.uid == memberId && 
                     request.resource.data.balance == resource.data.balance && // Cannot change
                     request.resource.data.role == resource.data.role) || // Cannot escalate
                  (isPocketAdmin(pocketId) &&
                   request.resource.data.balance == resource.data.balance); // Admin also cannot change
}
```

---

## Indexes Verification

### All Queries Covered

| Query | Repository Method | Index | Status |
|-------|------------------|-------|--------|
| Schools by user | `watchUserSchools()` | `createdBy` + `createdAt desc` | ✅ PR2 |
| Pockets by school | `listSchoolPockets()` | `schoolId` + `status` + `createdAt desc` | ✅ PR1 |
| My pockets | `listMyPockets()` | `createdBy` + `createdAt desc` | ✅ PR1 |
| Members by user | `addPocketMember()` | `pocketId` + `userId` | ✅ PR1 |
| Transactions by member | `streamTransactions()` | `pocketId` + `memberId` + `createdAt desc` | ✅ PR1 |
| Transactions by type | `streamTransactions()` | `pocketId` + `type` + `createdAt desc` | ✅ PR1 |
| Unpaid obligations | (Future UI) | `pocketId` + `userId` + `balance` | ✅ PR1 |
| Invites by code | `joinPocketByInvite()` | `pocketId` + `code` | ✅ PR1 |

**Total**: 8 composite indexes (all queries supported)

---

## Testing

### Manual Testing Checklist

1. **Unauthorized Access** (Should DENY):
   - [ ] Non-member reads pocket
   - [ ] Non-admin creates invite
   - [ ] Member updates balance directly
   - [ ] Member promotes self to admin
   - [ ] Member creates transaction for others

2. **Authorized Access** (Should ALLOW):
   - [ ] Member reads pocket
   - [ ] Admin creates invite
   - [ ] Member updates own name/email
   - [ ] Admin creates transaction
   - [ ] Admin updates transaction status

3. **Field Validation** (Should DENY):
   - [ ] Create school with invalid code
   - [ ] Create transaction with amount <= 0
   - [ ] Update transaction amount
   - [ ] Add unknown field to pocket

### Emulator Testing

See `test/firestore_rules_emulator.md` for:
- Setup instructions
- JavaScript test suite example
- Test cases for all rules

---

## Known Limitations

1. **QuickSplit Rules**: Still open - not hardened (deferred to avoid breaking changes)
2. **Last Admin Check**: Best-effort in rules, full check in repository (defense-in-depth)
3. **Performance**: Some helpers make multiple Firestore reads (acceptable for security)
4. **Emulator Tests**: Full suite requires JavaScript setup (Dart tests are docs-only)

---

## Deployment Steps

1. **Deploy Rules**:
   ```bash
   firebase deploy --only firestore:rules
   ```

2. **Deploy Indexes** (if not already deployed):
   ```bash
   firebase deploy --only firestore:indexes
   ```

3. **Verify in Console**:
   - Check rules are deployed
   - Check indexes are built (not "Building")

4. **Test in Staging**:
   - Test authorized operations
   - Test unauthorized operations
   - Monitor for errors

---

## Notes for Reviewer

### Design Decisions

1. **Schools are Public**: Any authenticated user can read schools (public metadata). Alternative (members-only) is commented.

2. **Pocket Access**: Members-only read. This is more restrictive than schools but appropriate for financial data.

3. **Transaction Creation**: Admins can create for anyone, members can create for themselves. This allows self-reporting while preventing abuse.

4. **Balance Protection**: Rules prevent direct balance changes. Balance updates only via transactions (handled in repository with Firestore transactions).

5. **Status Transitions**: Pocket status can only transition forward (active → archived/completed), not backward. Prevents accidental reactivation.

6. **Helper Functions**: DRY approach with reusable helpers. Some make multiple Firestore reads (acceptable for security, may need optimization later).

### Potential Issues

1. **Performance**: `isPocketAdmin()` makes up to 3 Firestore reads. Consider caching if performance issues arise.

2. **Last Admin Check**: Rule-level check is best-effort. Full validation is in repository (defense-in-depth).

3. **Member Self-Promotion**: Rule prevents role change, but full validation (admin count) is in repository.

4. **QuickSplit Compatibility**: QuickSplit rules remain open. Will be hardened in future PR to avoid breaking changes.

### Questions to Consider

1. Should schools be public (current) or members-only (alternative commented)?
2. Should members be able to create transactions for themselves, or only admins?
3. Should transaction status updates be allowed, or completely immutable?
4. Are the field validations too strict, or appropriate?

---

## Acceptance Criteria

- [x] Rules enforce access control for all Pockets entities
- [x] Field validation prevents invalid data
- [x] Balance cannot be changed directly
- [x] Role escalation prevented
- [x] Transactions are immutable (except status)
- [x] All repository queries have required indexes
- [x] QuickSplit rules unchanged (no breaking changes)
- [x] Rules are readable and well-factored
- [x] Test documentation provided

---

**Ready for Review**: ✅ Yes  
**Breaking Changes**: ❌ No  
**Requires Migration**: ❌ No  
**Deployment Risk**: 🟡 Medium (test in staging first)

