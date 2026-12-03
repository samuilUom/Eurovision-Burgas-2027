# Helpful / Полезно review votes

Run the entire **review-helpful.sql** file in the existing project's SQL Editor, after `setup.sql` and `restaurant-community.sql` have already been applied. Do not rerun the original `setup.sql` on an existing project. This migration is additive and rerunnable; it preserves reviews and existing votes. It has only been tested locally, not applied to the live project by Codex.

## Server contract

- `review_helpful_status(p_kind text, p_review_ids uuid[])`: accepts `toilet` or `restaurant` and up to 100 IDs. Returns existing reviews once each, with `review_id`, `review_kind`, `helpful_count`, `has_voted`. Guests may read totals. No voter identities are exposed. Missing/deleted reviews are omitted.
- `set_review_helpful(p_kind text, p_review_id uuid, p_helpful boolean)`: authenticated only. Pass the desired state (`true` to vote, `false` to remove), never a toggle operation or a voter ID. Repeating a request does not duplicate votes. Authors cannot vote for their own reviews. Returns one authoritative receipt.
- Each review has a parent-row lock during a write and a unique `(review_id, user_id)` key. Independent vote tables enforce foreign keys for both review types. User/review deletion cascades. RLS is enabled and direct table access is revoked; writes go through the authenticated RPC only.
- This feature covers reviews written in this app. Google reviews and Google ratings are unchanged.

## Track B integration

1. Capture `store.helpfulScope` when the review page opens; reload/reset on scope changes. Keep counts unknown while `review.helpful == nil` (the convenience count of zero is not evidence of a fetched zero).
2. Load visible review IDs using `store.loadReviewHelpful(kind:reviewIDs:scope:)`, in pages of at most 100. The store updates toilet reviews. Apply restaurant receipts with `feed.applyHelpful(receipt)` after checking the page/scope is still current. Refresh when a page or account changes.
3. Call `store.setReviewHelpful(kind:reviewID:helpful:scope:)`. Disable that review's button while `store.pendingHelpfulReviews` contains `AppStore.helpfulKey(kind:reviewID:)`. Disable voting on your own reviews and offer sign-in to guests. The server also enforces these rules.
4. Use the returned receipt directly; do not increment the count yourself. On an uncertain network result, retry the **same desired state** or reload status. An overlapping older read returns no receipts so it cannot undo a confirmed vote.
5. Ignore cancellation, and show a retry/error for other failures. A missing migration should disable votes with a setup message, without hiding the existing reviews. The existing restaurant snapshot endpoint has not changed; vote loading is explicitly separate and will not break older installations.

Helpful state is excluded from review encoding/decoding. Only the RPC can populate it. New fields therefore do not change saved reviews or trust author-controlled payloads.

## Local database checks

`tests/review-helpful.mjs` uses `@electric-sql/pglite` in a separate Node test workspace. It applies the actual base, category, restaurant, and helpful migrations to a disposable database. No live database credentials are needed. Coverage includes duplicate requests, removal, per-user state, self-votes, direct-write denial, private voter identities, batch bounds, migration reruns, and cascades. Parallel database transactions still warrant verification in a staging Supabase project before release; the local embedded engine exercises transactions sequentially.
