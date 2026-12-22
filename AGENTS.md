# MyMacNeverSleeps

**Close the lid. Keep things running.** This free macOS utility lets a MacBook finish a download, build or render with the lid closed, even without an external display. Keep the main experience to one ghost switch. Put preferences and voluntary developer support in Settings. Keep the app free of accounts, subscriptions and analytics.

## Resume work in a new chat

Start in [VladislavDegtyarenko/MyMacNeverSleeps](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps). Read [README.md](README.md) for user instructions and limitations. Use the user's language in chat and English for repository documentation, issues and pull requests (PRs).

1. Inspect the current branch, local changes and upstream before switching branches. Preserve unfinished work, including untracked files. A local commit may have no PR yet.
2. Read the relevant [issue](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/issues), including its description, acceptance criteria, comments and linked PRs. Check the [PR](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/pulls) description, review discussions, diff and checks before resuming it.
3. Compare the working folder, remote `main` and [latest release](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/releases/latest). A closed issue or merged PR does not establish that users have the change. Milestones can lag behind releases.
4. Summarize what exists, what remains and any unverified behavior. If GitHub is unavailable, state which facts come from local files alone.

Run these from the project root. The GitHub CLI (`gh`) needs repository access. Use the GitHub connector for equivalent queries when available.

```sh
git status -sb
git remote -v
git fetch origin main --tags
git branch -vv
git log --oneline origin/main..HEAD
git diff --stat origin/main...HEAD
gh issue list --state open --limit 100
gh pr list --state open
gh pr list --state merged --limit 10
gh release view --json tagName,publishedAt,url
latest=$(gh release view --json tagName --jq .tagName) && git log --oneline "$latest"..origin/main
```

For a specific task, replace `N` with the issue number and `M` with the PR number. Use `gh issue view N` and `gh issue view N --comments`, then `gh pr view M`, `gh pr view M --comments`, `gh pr diff M` and `gh pr checks M`. Check inline review threads on GitHub too.

## Build and verify

Use Apple silicon, macOS 14 or later, Xcode Command Line Tools and Python 3. The shell scripts compile Swift and C directly. The first build downloads Sparkle and verifies its checksum in [sparkle.sh](sparkle.sh).

```sh
sh test.sh
sh build.sh
open ./MyMacNeverSleeps.app
```

[CI](.github/workflows/ci.yml) runs the first two commands. [test.sh](test.sh) covers power decisions, translations, app identity, update policy, release notes and service lifecycle. [build.sh](build.sh) builds the helper, embeds its hash, packages the app and verifies its local signature. Git ignores both the build cache in `.build/` and the generated `MyMacNeverSleeps.app` bundle.

For UI work, test the actual changed surface. Check both directions of window and menu bar synchronization, closing the window, Settings and Quit as relevant. A preview cannot confirm a click on the system menu bar. Report simulated checks and hardware checks separately. End test sessions and restore any preferences you changed. Keep an awake Mac ventilated.

## Follow the state through the app

| Responsibility | Start here |
| --- | --- |
| Window, menu bar and Settings scenes | [MyMacNeverSleeps.swift](App/MyMacNeverSleeps.swift) owns one shared session and updater. [AwakeControls.swift](App/AwakeControls.swift) binds both switches to that session. |
| Interaction and feedback | [GhostSwitch.swift](App/GhostSwitch.swift) handles clicks and drags. `GhostTrack.swift` draws the spring animation after release in SwiftUI. `GhostMotion.swift` uses Core Animation for idle motion. `GhostDrag.swift` moves cached layers during drags. `GhostArtwork.swift` shares images for one appearance. `GhostVisibility.swift` stops hidden animations and releases the cache after both switches stay hidden for one minute. [SleepMessage.swift](App/SleepMessage.swift) defines status and copy. `MenuPanel.swift` and `MenuGhost.swift` render the panel and status icon. |
| Sleep decisions | [Session.swift](App/Session.swift) owns user intent, effective status, errors and service communication. [Power.swift](App/Power.swift) reads the battery and decides when to pause or stop. |
| Privileged operations | [Installer.swift](App/Installer.swift) installs the verified helper with administrator approval on first use. [Link.c](Service/Link.c) and `Link.h` connect Swift to [Daemon.c](Service/Daemon.c) over a local socket. |
| Preferences and language | [Preferences.swift](App/Preferences.swift), [AppLanguage.swift](App/AppLanguage.swift) and `Assets/*.lproj/Localizable.strings`. Keep keys and format placeholders aligned across all nine languages. Respect System Default, manual selection and English fallback. |
| Updates | [Updates.swift](App/Updates.swift) controls Sparkle. [Info.plist](Info.plist) defines the app identity, feed and update policy. |

Keep sleep decisions in the shared session. The switch records intent. Only the confirmed status tells the user whether closing the lid is safe for their running task.

- **Active** requires service acknowledgement and confirmation from macOS. Support AC, battery or both.
- **Paused** keeps the switch on and releases the sleep block. Resume when the selected power source returns.
- **Low battery** takes precedence on battery at or below the selected limit (default 20%). Turn off and require a manual restart, even after charging.
- **Off or error** releases the block. Explain failures. If restoration cannot be confirmed, show unknown status. Closing the window keeps the app running. Quitting ends the session.

The helper changes a system-wide sleep setting. It checks the connecting user, records ownership before changing the setting and attempts restoration on disconnect, timeout or restart. Preserve these safeguards and the periodic heartbeat. Test changes with [Tests/Service.c](Tests/Service.c). A rebuilt app does not automatically replace an installed helper. Check compatibility with existing installations.

Keep the legacy bundle ID `local.keepmymacawake.app`, service label `local.keepmymacawake`, related paths and preference keys stable. The rename from KeepMyMacAwake retained these identifiers so upgrades preserve settings and service access.

## Move from issue to merge

Use GitHub Issues as the backlog. Keep priorities and current status there. Avoid a duplicate local plan or Projects board.

1. For a new issue, describe the user outcome, scope, dependencies and testable acceptance criteria as checkboxes. Use the GitHub issue type for Feature, Bug or Task and a priority label such as `Priority: High`. Record agreed decisions and unresolved questions in the issue when authorized.
2. Reuse an existing task branch when continuing work. For a new task, start from current `origin/main` with a short lowercase branch such as `feature/menu-bar`, `bugfix/pause-status` or `chore/project-context`. Check for existing behavior before adding code. Ask before adding production dependencies.
3. Test the affected paths. Update the README for user-visible changes and this file when architecture, safety rules or workflows change. Keep temporary status and release numbers out of this guide.
4. Give the PR a clear English title that can appear in the app. Use `docs:`, `chore:` or `ci:` for maintenance so the release script can filter it. Follow the description pattern below. [PR #34](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/pull/34) shows how a change links to [issue #1](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/issues/1).
5. Review the complete diff against the common ancestor with the base branch. Check tests, unresolved feedback and the exact commit under review. Merge only with explicit user approval for that specific PR and passing checks. Prefer squash merge. Verify the merge and linked issue state on GitHub.

### PR description

```md
## What changed
Describe the user outcome, why it matters and any compatibility impact.

## Verification
List the commands and manual scenarios actually run, with results.
Call out checks that remain unverified.

Closes #N
```

Use `Closes #N` only when the PR completes the issue. For partial work, use `Refs #N` and list remaining criteria. At handoff, report the branch or PR, verification, remaining risks and whether the change is local, merged or released.

## Publish only on an explicit release request

Merges run CI. A maintainer separately runs [Release](.github/workflows/release.yml) on `main` with a newer version without the `v` prefix. The workflow sets bundle versions during the build. Use GitHub Releases to identify the public version.

- GitHub keeps technical Markdown. [sparkle_notes.py](.github/sparkle_notes.py) converts PR titles into grouped HTML for Sparkle. Optional plain-text `highlights` separated by `|` override those titles. See [PR #33](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/pull/33).
- Local builds hide update controls unless supplied with `SPARKLE_PUBLIC_KEY`. Keep the private signing key out of source, logs and chat. Sparkle signs the ZIP and update feed. Apple notarization is a separate process.
- Verify the published tag, arm64 ZIP and signed `appcast.xml`. For an end-to-end update check, use a separate copy of the previous public app with Sparkle. Check formatted notes, installation, restart, retained preferences and the final version. Version 1.1 requires a one-time manual upgrade.
