# Releasing Notepad for Mac

These steps are for maintainers. For local development, [run Notepad Dev](../CONTRIBUTING.md#set-up). Run all commands below from the repository root.

## Package a disk image

To build a universal preview for Apple silicon and Intel Macs, run the following from the repository folder.

```bash
./scripts/package-dmg.sh
```

The script writes `build/Notepad-<version>-preview.dmg`, using the version in `Resources/Info.plist`. Open it in Finder to check the drag-to-Applications install. The GitHub Actions build also produces a preview for review.

Packaging uses Python 3 with pip to fetch the pinned layout tools into a temporary directory. Edit `Resources/InstallerBackground.png` for the installer artwork and `scripts/installer-layout.py` for the Finder window and icon positions.

### Publish an in-app update

Notepad reads the HTTPS feed in [updates/appcast.xml](../updates/appcast.xml). Sparkle verifies the DMG against the Ed25519 public key in `Resources/Info.plist` before opening the download. This works with the ad-hoc preview DMG. Keep the matching private key in the release Mac's Keychain under the Sparkle account `com.kudala.notepad`, with a secure backup kept outside the repository.

1. Increase `CFBundleVersion` and give the release a new `CFBundleShortVersionString` so its DMG has a unique filename. Write the release notes in `Resources/ReleaseNotes/<CFBundleVersion>.md` before building. Settings → What's New reads the notes bundled with the installed build.
   - Use an optional short opening summary and group the highlights under `### Added`, `### Changed`, and `### Fixed` as appropriate.
   - Format each highlight as `- **Title.** Detail.` When it refers to a setting, use the setting's exact name in bold so What's New can link to the control.
2. Build and verify the disk image. Upload that exact file to a new GitHub release tagged at the build commit, passing the same Markdown file to `gh release create --notes-file` for the description.
3. Generate the appcast from the verified disk image and GitHub release. Set the tag and disk image path to the values used in step 2. The example below stages an appcast for `v1.7.3-preview`.

    ```bash
    release_tag='v1.7.3-preview'
    release_image='build/Notepad-1.7.3.dmg'
    sparkle_archive="$(./scripts/fetch-sparkle.sh)"
    mkdir -p build/sparkle-tools
    tar -xf "$sparkle_archive" -C build/sparkle-tools ./bin
    appcast_directory="$(mktemp -d "$PWD/build/appcast.XXXXXXXX")"
    staged_image="$appcast_directory/${release_image##*/}"
    cp "$release_image" "$staged_image"
    ./scripts/stage-release-notes.sh "$release_tag" "$staged_image" &&
    build/sparkle-tools/bin/generate_appcast \
        --account com.kudala.notepad --maximum-deltas 0 --embed-release-notes \
        --download-url-prefix "https://github.com/kudala-bharani/notepad-for-mac/releases/download/$release_tag/" \
        "$appcast_directory"
    ```

    The helper uses the authenticated GitHub CLI. Sparkle embeds the matching Markdown file directly in the appcast. An empty GitHub release description produces an ordinary update offer. Check that the new entry has the expected version, installer URL, signature, and release notes.

4. Before updating the live feed, test installation and relaunch using a previous updater-enabled build and sample notes. Check that the update dialog displays the release notes and the new build can restore the same drafts. Once the linked download is available, copy the staged appcast to `updates/appcast.xml` and commit it. Give any replacement build its own version and signed DMG.

### Prepare a public download

On the release Mac, install your **Developer ID Application** certificate with its private key in Keychain. Set up a local notarization profile with `xcrun notarytool store-credentials "notepad-notary"`. The command prompts for the account details. Then use your certificate’s actual name and the saved profile name.

```bash
export NOTEPAD_SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID)'
export NOTEPAD_NOTARY_PROFILE='notepad-notary'
./scripts/package-dmg.sh --release
```

The release output is `build/Notepad-<version>.dmg`. Test the downloaded image on a second Mac or a fresh user account. Drag the app into Applications, launch it, type a draft, quit, and reopen to check that **File → Restore Saved Tabs** recovers the draft. Attach the verified release DMG to the GitHub release. Apple describes certificate setup and notarization in [Signing your apps for Gatekeeper](https://developer.apple.com/developer-id/).
