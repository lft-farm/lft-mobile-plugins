---
name: android-play-signing
description: Prepare, locate, migrate, back up or recover per-app Android upload keys for Google Play. Check macOS Keychain migration, Play App Signing enrollment, SHA-256 certificate fingerprints and signed AABs, including wrong-key errors. Use for Android release signing across Unity, Flutter and Gradle projects.
---

# Android signing for Google Play

Start with a read-only inventory. Identify the developer account, app, exact release application ID (including flavor suffixes), and track. Check Play Console for existing listings including drafts, then check the release configuration and approved storage. A missing local keystore does not establish a new app. Report the scope of the search. Never print a secret, request one in chat, commit one, or put one in command arguments or build logs.

## Choose the correct certificate

| What is being checked | Compare with |
| --- | --- |
| Local upload key and signed Android App Bundle (AAB) | Upload key certificate for that app in Play Console |
| APK installed from a normal Play testing or production track | App signing key certificate applicable to that device, accounting for key upgrades |
| Local debug APK or Internal App Sharing build | Its own debug or sharing certificate. Exclude it from release evidence. |

Compare the SHA-256 of the DER-encoded **certificate**. An alias, a keystore file hash and an AAB checksum do not establish signer identity. An API service account only authenticates an API client.

## Select a path

For inventory or migration of existing builds, follow the [existing-app migration checklist](references/existing-apps.md). Keep preparation read-only for app projects and credentials. Compare the pre- and post-migration AABs against the registered upload certificate using `--compare`. Require independent recovery and a tested rollback before retiring the old credential source.

- **Existing app** — Check Play App Signing status and both certificates under app integrity. Locate the configured keystore and alias. Use `keytool -list -v -keystore "$STORE" -alias "$ALIAS"` with a secure prompt or managed credentials. Require a private key entry and a matching upload fingerprint before using it. Preserve legacy self-managed signing keys and any existing shared-key arrangement. If enrollment, account, or identity is unclear, pause the affected operation and explain what is missing.
- **New app** — Prefer a Google-generated app signing key and a separate upload key unique to this app. Check for distribution outside Play or shared signing requirements before choosing Google generation. Decide how to retain the app signing key if other stores must distribute compatible updates. Check for a previously prepared upload key before creating one. Registering or enrolling in Play, accepting terms, uploading, and publishing are separate operations. Only perform actions covered by the user's authorization.
- **Lost or mismatched key** — Stop the upload. Recheck package, flavor, alias and the correct certificate field. Try a verified backup first. With Play App Signing, an authorized account owner can request an upload key reset using a replacement public certificate. Wait for activation and recheck Play before switching builds. A reset affects the upload credential only. Do not replace a legacy app signing key or request an app signing key upgrade to fix an upload failure. Treat suspected compromise as an incident even if a backup works.

## Prepare and protect an upload key

For an authorized new key, use a fresh private directory outside source control and managed build output. Refuse an existing destination, including symlinks. Use an approved secret manager and a strong random password. On a POSIX host with a secure interactive terminal and JDK 17+, the following is an example for a **new** store. Set `STORE` to an absolute path ending in `.p12` and `ALIAS` to an app-specific name. Use a non-sensitive certificate subject. Never fall back to debug signing.

```sh
(
  set -eu
  umask 077
  : "${STORE:?}" "${ALIAS:?}"
  test ! -e "$STORE" && test ! -L "$STORE" || exit 1
  keytool -genkeypair -keystore "$STORE" -storetype PKCS12 -alias "$ALIAS" \
    -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Android Upload"
  keytool -list -v -keystore "$STORE" -alias "$ALIAS"
)
```

Keep the encrypted keystore in access-controlled storage and an encrypted backup at a separately approved destination. Keep password recovery independent of those files. Protect any local configuration with appropriate permissions and Git exclusions. Check that no secret was already tracked. Supply release credentials only at build time, including for Unity and Flutter. Verify the client supports the chosen store format before connecting a release build.

Restore the backup into an isolated private location without overwriting the original. Confirm the certificate fingerprint and sign a disposable local test archive with the restored private key. Verify its signature. Record any remaining recovery dependency, including a password available only on the original machine. For a reset, export only the public certificate with `keytool -exportcert -rfc -keystore "$STORE" -alias "$ALIAS"` to a fresh PEM file. Never send the upload keystore.

## Check the artifact

When preparing a submission, also run [app-icon-check](../app-icon-check/SKILL.md) on the selected release. The certificate check covers signing only.

Use the release variant's final application ID and version code from the built manifest. Compare them independently with the intended app and release. Run the included verifier from this skill directory with JDK 17+ using the upload SHA-256 from Play. Before first registration, compare with the approved local public certificate and label the result provisional.

```sh
java scripts/VerifyUpload.java "$AAB" "$EXPECTED_UPLOAD_SHA256"
```

The verifier checks a single signer on all payload entries, including the base manifest. It reads no keystore and performs no network operations. A failure blocks this upload. Investigate the cause before retrying. A pass cannot establish Play enrollment, package identity, acceptance or distribution. After an authorized first upload, read back both Play fingerprints, check the upload fingerprint again, and use the distribution certificate for services that authenticate Play-installed apps.

Record the app and account, key roles, public fingerprints, backup and restore status, artifact and checks in the authorized private project record. Use logical storage references and keep actual secrets out. Distinguish local verification, Play processing, test-track installation and public release.

[Android signing guide](https://developer.android.com/studio/publish/app-signing) · [Play enrollment and recovery](https://support.google.com/googleplay/android-developer/answer/9842756) · [JDK keytool](https://docs.oracle.com/en/java/javase/17/docs/specs/man/keytool.html)
