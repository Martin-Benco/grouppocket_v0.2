# Firestore Indexes - Query Mapping

This document maps each repository query to its required Firestore composite index.

## Index 1: Schools by User
**Query**: `schools` where `createdBy == userId` order by `createdAt desc`

**Repository Method**: `SchoolRepository.watchUserSchools(userId)`

**Index**:
```json
{
  "collectionGroup": "schools",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "createdBy", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Status**: ✅ Added in PR2

---

## Index 2: Pockets by School and Status
**Query**: `pockets` where `schoolId == X` and `status == "active"` order by `createdAt desc`

**Repository Method**: `PocketRepository.listSchoolPockets(schoolId)`

**Index**:
```json
{
  "collectionGroup": "pockets",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "schoolId", "order": "ASCENDING" },
    { "fieldPath": "status", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Status**: ✅ Added in PR1

---

## Index 3: My Pockets (by User)
**Query**: `pockets` where `createdBy == userId` order by `createdAt desc`

**Repository Method**: `PocketRepository.listMyPockets(userId)`

**Index**:
```json
{
  "collectionGroup": "pockets",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "createdBy", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Status**: ✅ Added in PR1

---

## Index 4: Pocket Members by User
**Query**: `pockets/{pocketId}/members` where `userId == X`

**Repository Method**: `PocketRepository.addPocketMember()` (duplicate check)

**Index**:
```json
{
  "collectionGroup": "members",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "userId", "order": "ASCENDING" }
  ]
}
```

**Note**: This query is on a subcollection, so `pocketId` is implicit from the path. The index is still needed for the `userId` filter.

**Status**: ✅ Added in PR1

---

## Index 5: Transactions by Member
**Query**: `pockets/{pocketId}/transactions` where `memberId == X` order by `createdAt desc`

**Repository Method**: `PocketRepository.streamTransactions(pocketId, memberId: X)`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "memberId", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Status**: ✅ Added in PR1

---

## Index 6: Transactions by Type
**Query**: `pockets/{pocketId}/transactions` where `type == "obligation"` order by `createdAt desc`

**Repository Method**: `PocketRepository.streamTransactions(pocketId, type: TransactionType.obligation)`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "type", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Status**: ✅ Added in PR1

---

## Index 7: Unpaid Obligations (by User and Balance)
**Query**: `pockets/{pocketId}/members` where `userId == X` and `balance < 0`

**Repository Method**: Used for "unpaid obligations" UI (not yet implemented, but index ready)

**Index**:
```json
{
  "collectionGroup": "members",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "userId", "order": "ASCENDING" },
    { "fieldPath": "balance", "order": "ASCENDING" }
  ]
}
```

**Note**: Firestore doesn't support `<` operator directly. This index supports the query structure, but client-side filtering for `balance < 0` is still needed.

**Status**: ✅ Added in PR1

---

## Index 8: Invites by Code
**Query**: `pockets/{pocketId}/invites` where `code == X`

**Repository Method**: `PocketRepository.joinPocketByInvite(code: X)`

**Index**:
```json
{
  "collectionGroup": "invites",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "code", "order": "ASCENDING" }
  ]
}
```

**Status**: ✅ Added in PR1

---

## Single-Field Queries (No Composite Index Needed)

These queries use single-field filters on subcollections and don't require composite indexes:

1. **Members by Email**: `pockets/{pocketId}/members` where `email == X`
   - Single-field query on subcollection
   - No composite index needed

2. **School by Code**: `schools` where `code == X`
   - Single-field query
   - No composite index needed (unless used frequently, then add single-field index)

---

## Summary

- **Total Indexes**: 8 composite indexes
- **Added in PR1**: 7 indexes
- **Added in PR2**: 1 index (schools by user)
- **All Queries Covered**: ✅ Yes

All repository queries are supported by the indexes defined in `firestore.indexes.json`.

