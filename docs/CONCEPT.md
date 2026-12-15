# ToolTrack Backend — concept

The product source of truth for the ToolTrack API. Each decision is a `### n.m Title status`
block with a `**Why:**` line; list them with `grep -n '^##' docs/CONCEPT.md` and read one with
`grep -n '^### 1.2' docs/CONCEPT.md`. Never change an accepted decision without the author's
consent (`docs/WORKFLOW.md`).

How the code is built is in `docs/ARCHITECTURE.md`; the HTTP contract is `docs/api.md`.

## 1. Constraints

The decisions below were the "Things to leave alone unless asked" list in `CLAUDE.md`, recorded
here on 2026-12-15 without change.

### 1.1 Three roles, duplicated into a CHECK constraint accepted

The three roles (`viewer`, `editor`, `admin`) and their capabilities stay as they are, and the role
column keeps its CHECK constraint listing them.

**Why:** They are the product, and they are duplicated into a CHECK constraint on purpose.

### 1.2 Registration always creates a viewer accepted

Registration always creates a `viewer`; only an admin promotes an account.

**Why:** Signing up is open, so a new account starts with the least it can do; an admin promotes
from there (README "Roles").

### 1.3 Bootstrap admin emails accepted

`TOOLTRACK_BOOTSTRAP_ADMIN_EMAILS` stays: accounts on that list resolve as admins whatever the
database says (never overriding `status = 'disabled'`).

**Why:** It is what stops an installation from locking every admin out, and what lets the first
admin sign in on a fresh database, where every registration is a viewer.

### 1.4 Password hashing: PBKDF2-SHA512, 210 000 iterations accepted

Passwords are hashed with PBKDF2-SHA512 at 210 000 iterations.

**Why:** Accounts already hold hashes made this way. Changing it needs a re-hash path for existing
accounts, not just a new constant.

## 2. Pillars

To be set with the author in `/concept`.

## 3. Scope

To be set with the author in `/concept`. What exists today is described in `README.md` and
`docs/api.md`.

## 4. Milestones

To be set with the author in `/concept` and `/plan` (GitHub milestones).
