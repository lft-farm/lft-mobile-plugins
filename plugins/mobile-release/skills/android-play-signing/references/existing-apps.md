# Migrating an existing upload key on macOS

Work on one release variant at a time. Keep the existing private key, alias and signing arrangement. A request for inventory or preparation ends after step 1. Never publish app names, storage locations, account details, fingerprints, logs or screenshots in a public issue or PR.

## 1. Establish the baseline without changing anything

- In a private record, identify the developer account, exact package, track and release variant. Include drafts. Check Play App Signing and record the **upload** certificate SHA-256 separately from current and previous **app signing** certificates. If the upload field is absent, leave it unresolved. Preserve legacy self-managed and shared keys for separate review. Check for reuse across apps and roles.
- Trace the final signer from the build entry point. Inspect overrides, generated projects, worktrees and post-build signing. Note the store type, logical reference, alias, credential sources and whether the two passwords are managed separately. Check Git tracking and exposure in history, commands and logs without printing values. Treat tracked credentials as a potential incident for private review. Removing a file from the current tree does not remove its history.
- Use a known release AAB, read its package and version code from the built base manifest and run the single-bundle check in [SKILL.md](../SKILL.md#check-the-artifact) against Play. Record its provenance. Exclude debug, sharing and unverified builds. A readable public certificate does not prove access to the private key.
- Record unresolved evidence and the approved destinations for the primary store, backup and independent password recovery. Keep the current build path intact. Pause for missing authorization or uncertain identity.

## 2. Stage a reversible build change

Only proceed with an authorized migration. Confirm a private key entry and its certificate against Play before copying. Preserve the encrypted keystore byte for byte in a fresh owner-only directory outside Git, synced folders and build outputs. Reject symlinks and existing targets. Verify permissions, file integrity and certificate identity. Avoid changing store format or passwords during the move.

Use separate macOS Keychain generic password items scoped by developer, release package, alias and purpose (store or key). Even when both values currently match, resolve each independently. Use Keychain Access or an approved local helper that accepts hidden input and refuses overwrites. Never pass passwords in command arguments, print them, or copy them into a project file.

- At release build time, query the exact items with the [Keychain Services API](https://developer.apple.com/documentation/security/searching-for-keychain-items). Require success and nonempty values for **both** before signing. Preserve the values exactly. Stop on denial, cancellation, absence or invalid data. Never fall back to the old file, the other password, an unsigned release or a debug key.
- For Gradle and Flutter, wire the two values separately to the release signing configuration. Protect against [configuration cache persistence](https://docs.gradle.org/current/userguide/configuration_cache_requirements.html#config_cache:secrets). Disable configuration caching for the migration check. For Unity, limit credentials to the signing operation and clear temporary player settings in a finally block. If signing after export, check the final artifact.
- Use a build-only path without uploads. Avoid shell tracing, environment dumps, build scans and verbose logs. Test missing store and key items separately with disposable inputs. Require a failed release and no reusable stale output. Check that debug builds do not request release credentials.

## 3. Prove recovery and rollback before retiring plaintext

1. Keep an encrypted backup on a separately approved physical medium. Recover **both** passwords independently of the original Mac and of the backup files. A login Keychain on that Mac alone is insufficient.
2. Restore into a fresh isolated private directory. Check the private key entry and upload certificate again. Sign a disposable local archive with the restored key, verify its signature and compare its signer certificate to Play. Do not submit this archive.
3. Build a fresh release AAB via the staged path. Independently check the package and intended version code of each artifact. From the skill directory, use JDK 17+ and the SHA-256 read directly from the Play upload field.

   ```sh
   java scripts/VerifyUpload.java --compare "$BEFORE_AAB" "$AFTER_AAB" "$EXPECTED_UPLOAD_SHA256"
   ```

   Both AABs must pass payload and signer verification against that same certificate. Stop on any error. The tool rejects two paths to the same file. It cannot establish build provenance, package identity, password recovery or Play acceptance.
4. Rehearse a return to the previous configuration in isolation and recheck the resulting release signer. Verify the staged configuration again. Record the result of each check. Only retire plaintext dependencies for that app once recovery, rollback and all signature checks pass. Keep original material until separately authorized to dispose of it.

## Private record per app

| Record | Evidence to retain privately |
| --- | --- |
| Identity | Account, package, variant, track, Play enrollment, check date |
| Certificates | Upload, distribution and historical roles, shared-key exceptions |
| Current build | Source revision, signing step, logical references, exposure flags |
| Artifacts | Before, after and rollback package, version code, signer and provenance |
| Recovery | Separate medium, independent password recovery, isolated test signature |
| Decision | Missing-item tests, remaining blockers, rollback result, plaintext retirement status |

Keep credentials out of this record. No step authorizes a key reset, Play settings change, upload or release.
