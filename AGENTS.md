# AGENTS.md — shared ground truth for coding assistants

For any AI working on this repository: Claude Code, ChatGPT/Codex, or anything
else. One file, so two assistants do not hold two different beliefs about how
this thing is built.

Not to be confused with `plugin/workspace/AGENTS.md`, which is Orion's OWN
runtime instructions — how the assistant behaves when it is running. This file
is about the codebase.

**HANDOFF: `HANDOFF.md` (last updated 2026-09-07)** — where the program is, all
85 phases with what is unmet on each, what only Nick can do, and the lessons this
project keeps re-learning. Read it first. It is the ONLY handoff: four parallel
narratives were consolidated into it on 2026-09-07, because four files each
claiming to say where the program stood was four chances to read the stale one.

The one exception is `docs/planning/v2/HANDOFF.md`, which is CLOSED and says so at the
top. It survives only because `PHASE_GATES.json` cites it as evidence for phases
1–33; it is a record, not a place to look for what is current.

Other companions: `LEARN.md` → `docs/learn/` (a full study guide to the codebase, snapshot `6c93032`: architecture, history, every prompt/tool/API call, walkthroughs; start at `docs/learn/00_START_HERE.md`), `docs/planning/` (design docs, including one `PHASE_N_PLAN.md` per
phase), `native/Orion/README.md` (the app), `NICK-TODO.md` (what Nick is waiting
on). Phase 32.5's product charter and additive recovery gates are in
`docs/planning/v2/PHASE_32_5_CAPABILITY_CHARTER.md` and
`docs/planning/v2/ROADMAP_AMENDMENTS.json`; `docs/planning/v2/SESSION_LOG_2026-08-25.md`
summarises phases 5–20 on one page. Read those before changing v2 contracts or
the OpenClaw integration.

Last updated 2026-09-07.

---

## Where the program is, and how to read a phase

**Current phase status comes from `docs/planning/v2/PHASE_GATES.json`; current
product and installed-state evidence comes from `HANDOFF.md`.** The old
“Phase 34 onward” snapshot here is superseded. Historical closure records do not
prove that a capability is connected to the current product route.

85 numbered phases, manifest at `docs/planning/v2/MANIFEST_PHASES.json`, generated
from `~/Desktop/Orion v two implementation plan.md`. **Phase numbers are the only
vocabulary for what comes next.** Phase 40 was opened out of order because Nick's
move to London had a date on it; that is a recorded deviation with
`entrySatisfied: false`, not a new scheme.

### The interpretation rule

> **Where a phase's requirements refer to the Python runtime or to `orion/*.py`,
> interpret them against the LIVE stack — the Swift app in `native/Orion` and the
> TypeScript plugin in `plugin/orion-control`. The Python package is
> not the implementation path. This changes how requirements are READ; it does
> not change their ORDER.**

The manifest's Phase 0 was told to "document the current Python runtime". By the
time it was written the UI already talked to a Node gateway by CLI subprocess,
and `orion/*.py` had been declared not-the-implementation-path three weeks
earlier. So a phase whose text says "add this to the Python service" almost
always means the Swift app or the TS plugin. Phase 33 was built that way — into
the live Mac app — and that was right.

What the rule does **not** license is reordering. On 2026-09-01 a session took
"Phase 0 named the wrong stack" and concluded the whole sequence was invalid,
replacing the numbered phases with lettered batches A-H. That was withdrawn the
same day. The inference was never checked against the downstream phases and it
does not survive checking: Phases 34-39 are Health UI, Health Journal, Behavior
Correlations, Experiment Mode, Health-Aware Planning and Daily Planning, and not
one of them has a Python dependency to inherit. It also lost the person it was
for — Nick tracks numbered phases, and "Batch C" named nothing he could find in
the manifest.

**There is no Batch C onward.** "Batch A" and "Batch B" survive as labels on two
bundles of 2026-09-01 work in the handoffs: Phase 33 plus Phase 43, and Phase 40.
Anything telling you the next work is a letter is out of date.
`docs/planning/v2/PROGRAM_CORRECTION_2026-09-01.md` carries the full reasoning, and its
findings — the three-stacks inventory, the live-defect list, the parity-harness
scope warning — are still worth reading. Its §5 is not.

---

## Relay protocol

Two assistants work on this repo and neither sees the other's chat. These files
are the entire channel, so treat them as the job rather than the paperwork.

**Read before you touch anything:** this file, `HANDOFF.md`, `NICK-TODO.md`, and
— only for the history of phases 1-33 — the CLOSED `docs/planning/v2/HANDOFF.md`,
which ends on 2026-09-01 and says so at the top. `HANDOFF.md` is the live one and
the only one. For work after Phase 32, also read
`docs/planning/v2/PHASE_32_5_CAPABILITY_CHARTER.md` and
`docs/planning/v2/ROADMAP_AMENDMENTS.json`.

**A handoff's date is when it was written, not when the work stopped.** This has
already cost a session. On 2026-08-19 Codex wrote its handoff at 18:32, kept
working until 18:47, and then hit zero credits — so the file listed as "next" a
slice that was already built, tested, installed, and proven live. Never take the
last write as the end of the work. Verify against the machine:

```bash
git log -1 --format='%H %ci %s'          # what is actually committed
git status --short                        # this tree is always dirty; that is normal
find . -newermt "<handoff date>" -not -path './.git/*' -not -path './.build/*'
tail -5 ~/.openclaw/logs/config-audit.jsonl        # live config changes, with argv
gzcat ~/.openclaw/orion-controlled/archive/ledger-*.jsonl.gz   # what actually ran
ls -lat ~/.codex/sessions/*/*/*/rollout-*.jsonl | head          # Codex's own tool log
```

That last file is the good one. The auto-review thread inside it carries the main
agent's full numbered transcript — every command, every result — so you can
recover exactly where a dead session stopped instead of guessing.

**When the manifest and reality disagree, register it — do not improvise.**
`docs/planning/v2/PHASE_GATES.json` holds two lists for this. `pendingGateAmendments`
is for a gate whose text rests on an assumption the built system contradicts:
record proposed replacement wording, keep working under a recorded deviation, and
amend them together in one reviewed pass. `scopeNotInManifest` is for something
Nick wants that no phase covers: record what already exists and where it would
belong. Bending a gate in the moment, or building outside the requirements source
without saying so, is how a program stops meaning anything. Tests enforce that
entries stay well formed.

**Additive checkpoints are not numbered phases.** Phase 32.5 records product
intent and recovery work without changing the fingerprinted 0-84 sequence.
`scripts/orion_v2_phase_gate.py` currently reads records under
`PHASE_GATES.json`'s `phases` object, so it does not mechanically block on the
stable `REC-*` IDs in `ROADMAP_AMENDMENTS.json`. Treat that as an explicit tool
limitation, not permission to skip them: check the amendment register before a
new batch or consequential live v2 path, and never claim the checker enforced
what it ignores.

**Close roughly ten-phase batches with review, then a learning checkpoint.**
Nick's 2026-08-27 workflow is: independent review against requirements and the
current tree; repair findings; rerun meaningful checks; write a readable batch
report; scan for secrets; then make detailed local commit checkpoint(s) covering
only that batch. The report records what, why, alternatives, review findings,
actual proofs, limitations and rollback so Nick can study the history later.
The reviewer sees code and source requirements, but should not be primed with
the implementer's conclusion. Full procedure and the existing mixed-backlog
recovery plan are in the Phase 32.5 charter, section 6.

**Commit and push every finished piece of work (Nick, 2026-09-30).** ORION's
GitHub repo is on Nick's resume, so `main` must always reflect the real state.
When a unit of work is finished and its tests pass: scan the staged diff for
secrets, commit it in logical groups with conventional messages (`feat(life):`,
`fix(remote):`, `docs:` …) whose body says what changed and why, then push the
working branch AND fast-forward `main` (`git push origin HEAD:main`; never
force). Update README.md when the architecture or capabilities change, and add
a HANDOFF.md entry. No Co-Authored-By lines. Do not commit half-finished work
or after every response; do not leave finished work sitting uncommitted.
(On 2026-09-30 the whole backlog was committed in ten grouped commits and
`main` fast-forwarded to faf8d4e, so the tree starts clean.)

**Check the date, do not infer it.** A long session can span days, and file
mtimes tell you when something was last touched, not when today is. Run `date`
before writing a dated entry. An agent session on 2026-08-23 wrote three days'
worth of entries dated 2026-08-20 because it anchored on the mtimes it happened
to be reading.

**It has now happened twice, to a session that had read this paragraph.** On
2026-08-27 a session that opened on the 25th dated two handoff entries, two phase
gates and a review record as 2026-08-26, because it ran `date` once at the start
and never again. Sessions here routinely span a day boundary and a long one can
span two. `date` costs nothing; run it immediately before you write any dated
record, not once at the beginning. If you are recording work that took hours,
the date you checked when you started is already suspect.

**Write before you finish.** Append a dated section to `HANDOFF.md` (newest
first, and `docs/planning/v2/HANDOFF.md` too for v2 work) covering:

- what state you found, and where the previous session's record was wrong;
- what changed and why, including alternatives you rejected;
- verification — actual numbers and command output, not "tests pass";
- live/installed state: what is running, what flags are set, what was deployed;
- the rollback path, in the repo (`.builds/`), never in `/private/tmp` — that
  path does not survive a reboot;
- the exact next step, and which shared files it needs.

An entry that only says what you did is half an entry. The next assistant needs
the state of the world, because it cannot ask you.

---

## The one invariant

**The app's code-signing identity must never change.** Everything else here is
detail; this is the thing that breaks users.

macOS binds TCC permissions (microphone, accessibility, speech) to the app's
*designated requirement*:

```
identifier "com.nickmadaio.orion.app" and certificate leaf = H"171a72ab4922a629de353811e065ce2c5820ac09"
```

Ship a build whose requirement differs by one byte and macOS treats it as a
different application. Every permission resets, every stored token becomes
unreadable, and a second "Orion" appears in Privacy & Security. The user did
nothing wrong and gets no explanation.

Consequences you must respect:

- **Never ad-hoc sign.** `make_app_bundle.sh` now hard-fails rather than falling
  back. `--allow-adhoc` exists for throwaway builds and must never be used for
  anything a user will run.
- **Never casually regenerate the signing certificate.** A new certificate is a
  new identity and resets everything. It is sometimes necessary (see expiry
  below) but it is a decision, not a step.
- **Check before shipping:** `scripts/orion-identity-check` compares a built
  bundle's requirement against the installed app. Exit 0 = safe. Anything else
  means do not publish.

### The Keychain does NOT work this way — measured 2026-08-18

TCC survives rebuilds. **Keychain ACLs do not.** Legacy (file-based) Keychain
items bind their ACL to the specific BINARY, not to the signing identity. Proven
with two binaries compiled from near-identical source, signed with the same
certificate and identifier, differing only in cdhash: the second one was
prompted for an item the first one created.

So every new build prompts once per stored secret — roughly fifteen dialogs —
and "Always Allow" only whitelists that one build. This is the "million Keychain
permissions" problem and the signing certificate does not fix it.

The prompt-free path is the data-protection Keychain
(`kSecUseDataProtectionKeychain`), which is entitlement-gated rather than
ACL-gated. It is **unavailable to a self-signed app**, also measured: claiming
`keychain-access-groups` gets the process SIGKILLed by the kernel, and without
that entitlement every data-protection call returns `-34018`. It needs a real
Apple team identity (Developer ID).

Do not repeat these experiments casually — each one costs the user a dialog.

**The certificate expires 2027-07-31.** The build warns from 90 days out and
refuses to build after. Renewal costs one permission reset, so plan it.

---

## Layout and commands

| Thing | Where |
|---|---|
| The Mac app (Swift, SwiftPM) | `native/Orion/` |
| Pure domain logic, no I/O | `native/Orion/Sources/SessionDomain/` |
| State files, history, locks | `native/Orion/Sources/SessionService/` |
| The OpenClaw plugin | `plugin/orion-control` |
| Runtime data the app reads/writes | `~/.openclaw/orion-controlled/` |
| App log | `~/.openclaw/logs/orion-app.log` |

```bash
# Build a signed .app bundle (also stamps version + verifies the signature)
native/Orion/make_app_bundle.sh

# Install it
cp -R native/Orion/.build/Orion.app /Applications/

# Unit tests — 367 of them. Use THIS, not `swift test`.
native/Orion/Tests/run-domain-test.sh

# End-to-end update test (builds, signs, serves, installs, asserts)
native/Orion/Tests/run-update-test.sh
native/Orion/Tests/run-update-test.sh --tamper   # must REFUSE
```

`swift test` fails with "no such module 'XCTest'" because `xcode-select` points
at CommandLineTools. The wrapper sets `DEVELOPER_DIR` for one invocation. Do not
"fix" this by changing the machine's active developer directory.

---

## Versioning

- `native/Orion/VERSION` holds the semantic version (currently **1.2.0**), read
  at bundle time.
- `CFBundleVersion` is `git rev-list --count HEAD` (**146** on 2026-09-01; run
  it, do not trust this number). It only
  ever goes up. **Do not rewrite published history** — the build number would go
  backwards and updates would stop being offered.
- `ORION_VERSION`, `ORION_BUILD_NUMBER`, `ORION_BUNDLE_OUT` override all of this,
  for the release script and the update test only.

---

## Auto-updates (Sparkle)

Added 2026-08-18. Sparkle **2.9.6** via SwiftPM — the only third-party
dependency in a package that is otherwise Apple-frameworks-only. That was a
deliberate exception; do not treat it as precedent.

- `Sources/Orion/UpdateController.swift` — the updater and its policies.
- The framework is embedded and signed **inside-out** by `make_app_bundle.sh`
  (XPC services → Updater.app → Autoupdate → framework → app). Signing the app
  first seals a hash of its contents, so anything signed afterwards invalidates
  it. The build verifies with `codesign --verify --deep --strict` and fails if
  the order was wrong.
- EdDSA public key lives in `Resources/Info.plist` as `SUPublicEDKey`
  (`XpJLRMEJj6NI7CBHBI1JNhIWr8UG94GDXywVw6YMgHI=`). **The private key is in
  Nick's login Keychain and is not backed up yet.** Losing it means never
  shipping an accepted update again.

Two policies that are not Sparkle defaults, both load-bearing:

1. **Nothing on the launch path.** The updater starts 30s after launch. This app
   has already lost an afternoon to a launch path that waited on securityd; an
   update check reaches the network, which can hang without erroring.
2. **Never interrupt an active focus session.** Checked before a check runs and
   again before the relaunch. Gated on `.running` specifically — *not*
   `snapshot().isRunning`, which stays true for `waitingForReturn` indefinitely.
   Postponement has a six-hour ceiling, because "wait for a good moment" is one
   stuck state away from "never".

### Not done yet

- **No rollback if an update crashes on launch.** Sparkle will not catch this.
  `scripts/orion-forge` already solves the shape locally — keep
  `Orion-previous.app`, verify the launch, restore if it dies — and that pattern
  should be carried into the update path before anyone else installs Orion.
- **No feed.** `UpdateController.defaultFeedURL` is still the placeholder
  (`ORION_OWNER/ORION_REPO`), so "Check for Updates" has nothing to check
  against. Since 2026-09-01 it detects this itself (`feedIsPlaceholder`) and
  says so, instead of making a request certain to fail and blaming the network —
  38 checks had failed that way since 2026-08-18. Pointing it at
  `github.com/NickMadaio/orion` would not fix it either: that repo is private, so
  `raw.githubusercontent.com` will not serve an appcast from it uncredentialed.
  What is missing is an appcast and one published release, not working code —
  `Tests/run-update-test.sh` drives the whole install path against a local
  `file://` feed.
- **No release script** yet. It must gate on: clean tree, tests green, identity
  check, deep signature verify.
- Not notarized, so the app is Gatekeeper-blocked for anyone but Nick. Public
  distribution needs a Developer ID (Apple Developer Program, $99/yr).

  **Nick decided on 2026-09-01 that the $99 comes at the very END of the
  program. It is not a blocker and not an open decision — do not raise it as
  either.** Build so a Team ID is a configuration change when it arrives.
  `MobileCore/Health.swift`'s `HealthStore` + `RefusingHealthStore` is the
  pattern. The Keychain already qualifies too, contrary to a first reading of it
  the same day: the whole app touches it in exactly **two** places —
  `Connections.swift`'s `enum SecretStore` and `VoiceProviders.valueFromKeychain`
  — four `SecItem*` calls, so the data-protection switch is four query
  dictionaries in two files. `tests/test_keychain_call_sites.py` pins that, in
  both directions, because a third call site appearing quietly is the thing that
  would turn a small edit into an excavation. It also refuses
  `kSecUseDataProtectionKeychain` and `keychain-access-groups` while self-signed,
  since claiming either today gets the process SIGKILLed on launch. Registered in
  `ROADMAP_AMENDMENTS.json` under `foundationForTheAppleDeveloperProgram`.

---

## Running the suites

Not obvious, and it cost a session twenty minutes to work out: **pytest is not
installed** and never has been -- this repo's Python has zero third-party
dependencies. The Python suite is unittest, and plain `discover` from the repo
root finds nothing because `tests/` has no `__init__.py`:

```bash
PYTHONPATH=. ./.venv/bin/python -m unittest discover -s tests -t tests -q
```


`orion_v2_secret_scan.py` has **no default allowlist path**. Run without
`--allowlist docs/planning/v2/secret-scan-allowlist.json` it reports the reviewed
synthetic fixtures as unexpected findings, which reads like a leak and is not one.

The v2 check scripts, all read-only:

| script | what it proves |
|---|---|
| `orion_v2_capability_check.py` | the capability registry still describes the compiled catalog |
| `orion_v2_policy_check.py` | the policy engine is never more permissive than the live gate (390 combinations) |
| `orion_v2_audit_check.py` | nothing survives redaction, and every live task-ledger row fits the v2 contract |
| `orion_v2_schema_check.py` | schema, migrations and the manifest's 26 tables agree (`--sql` prints the DDL) |
| `orion_v2_sync_check.py` | Python and Swift order a conversation identically |
| `orion_v2_mobile_check.sh` | MobileCore compiles and its 363 assertions pass |
| `orion_v2_phase_gate.py --phase N` | that phase's requirements are recorded and open |

Two more live under `native/Orion/Tests/`, both compiling the REAL app sources:

| script | what it proves |
|---|---|
| `run-health-firewall-test.sh` | no raw HRV, resting heart rate, recovery, sleep score or strain survives into a model prompt — asserted by pulling every number out of the generated text, not by grepping for words |
| `run-capability-test.sh` | the profile ladder matches the plugin's, and every live config flag has a Settings switch |
| `run-location-contract-test.sh` | the Mac app decodes the exact bytes `orion-timezone` writes, and both runtimes agree which zone NAMES are storable |
| `run-timezone-set-test.sh` | `orion-timezone set` re-homes every cron job, is idempotent, and REFUSES TO WRITE THE RECORD when a job did not actually move |

`scripts/orion-lock` is the off switch (Phase 43): it drops the permission
profile to `restricted_read_only` and disables every cron job. `orion-lock
status` reports both without changing anything.

`scripts/orion-timezone` is where Orion's HOME zone lives (Phase 40). `status`
shows home versus the machine and what every cron job is pinned to; `plan
<zone>` dry-runs; `set <zone>` re-homes the cron jobs, the weather default and
the record together, verifying by re-reading rather than by trusting exit
codes. `~/.openclaw/orion-controlled/location.json` is the record, in exactly
`TimeZonePolicy`'s Codable shape. **Nick's cron jobs are still on
`America/New_York` on purpose** — he lands in London 2026-09-08 and
`orion-timezone set Europe/London` is the one command that moves everything.

`scripts/orion-project` tracks work with dated milestones — the horizon between
a calendar event (a moment) and an open loop (no date at all), which nothing
could see before. `orion-standing` surfaces a milestone three days out and
reports a passed one as unaccounted-for rather than rescheduling it.

**Xcode 26.6 is installed, but `xcode-select` points at CommandLineTools**, so
plain `xcodebuild`, `xcrun` and `swift` use the wrong toolchain and report that
there is no iOS SDK. There is one. Override per command, no sudo needed:

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun --sdk iphonesimulator --show-sdk-path    # iPhoneSimulator26.5.sdk
xcrun simctl list devices available            # five iPhone simulators
```

`scripts/orion_v2_mobile_check.sh` sets it and builds MobileCore for the iOS
simulator on every run, which is what keeps "MobileCore imports no platform
framework" true rather than aspirational — importing AppKit into it fails the
check with exit 1.

**XCTest and swift-testing both work**, through the same override — the
`native/Orion` section above has documented this since long before the mobile
package existed, and `Tests/run-domain-test.sh` runs 367 XCTest cases that way.
MobileCoreCheck is an executable rather than a test target because it also runs
with Command Line Tools alone and is proven to exit non-zero; converting it to a
`swift test` target with the same wrapper pattern would be more consistent with
`native/Orion` and is a reasonable thing for a later session to do.

## Replay: the regression guard (w20)

Nick: "every time we take a few steps forward we take a million backwards". `scripts/orion-replay` replays his real turns against the routing
and grades PROPERTIES (which route took it, which script ran with which args, every ask in a multi-ask message addressed, banned reply shapes
such as "say it again", a bare "…", "I couldn't run that lookup", third-person ORION), never exact text.
- **Deterministic layer** (CI, `orion_v2_ci_check.sh`, `orion-deploy`): `scripts/eval/replay/cases.json`, 66 anonymised paraphrases (all 41
  tube-audit turns, good turns that work today, bugs found while building it) through `registerLocalRouting` with recorded model outputs and
  recorded scripts (`plugin/orion-control/src/replay/`). Runs in `npx vitest run src/replay` and `node scripts/orion-replay`. Exit 1 only for
  a case NOT marked `expectFail`. A fixed bug shows as XPASS: delete its `expectFail`; `--strict` makes that an error.
  When you fix an audit bug, flip its case to a plain pass in the same commit. When you add a code route, add a good turn for the turns it
  must NOT take (E4/E10/E17: the workout route took "add gym 10 to 11pm").
- **Live layer** (`orion-replay --live`, on demand): real local models (Ollama only, never a cloud model) on the private corpus and on both
  schedule suites. Corpus: `node scripts/lib/replay/build-corpus.mjs` writes `~/.openclaw/orion-controlled/evals/replay/real.cases.json` (his
  real words; NEVER in the repo). Each Session has its own temp `ORION_CONTROLLED_DIR` with its own eval marker and sandbox calendar, so no
  marker is ever left in the live state dir and nothing touches the real calendar, Notes or Mac. Only the scheduler and agenda run for real;
  every other script is a recorder. `--desk M --worker M` swap models, `--compare BASELINE.json` lists cases that passed then and fail now.
  `scripts/orion-replay-bakeoff` runs several model setups in turn and restores the original two.
- Case fields that matter: `recorded` (desk decision, schedule form, worker reply, `obey` for a desk tool move, scripts), `prior` (earlier
  turns in the same chat: repeat guard, "undo", pending questions), `outreach` (the line he is replying to), `expect` (route, calls, noCalls,
  asks, replyHas/replyLacks, promptLacks). The M13 turn (phone command delivered late) is Swift (LinkEngine) and is counted as skipped.

## Change discipline (in force from 2026-11-16)

From the 2026-11-16 evaluation (59% of commits since 10-16 were fixes; `local-routing.ts` took 211 commits in 26 days):

- **No new phrase or regex routing rules.** A model miss becomes a replay case (`scripts/eval/replay/cases.json`), and is fixed by a better tool description, schema, example or validator, or by the intent parser. Rules stay for safety replies, exact commands and argument checks.
- **One change stream at a time on `plugin/orion-control/src`.** No parallel branches merged into the routing code. Work in new files (jobs lane, scripts) may run alongside.
- **The replay guard gates every plugin change**: `node scripts/orion-replay` must show 0 FAIL, and `scripts/orion-eval-trend run` records the result. A reviewer who did not write the change looks at it before deploy.
- **`dist/` is regenerated, never hand-merged.** On a conflict, rebuild with `npm run build`. CI fails on a stale dist.
- **"Fixed" means used live**, not tests plus prose. Say which of tests, text route, voice and real use a fix has been through.
- **Routing intent goes through the parser track** (branch `w20/parser`), not a second tool surface. Tool descriptions and Tool Search are for the free-form tool use the parser does not cover.

## Traps that have already bitten, do not reintroduce
- **Stop ORION with Settings or Full Shutdown, never `launchctl bootout` by hand; `orion-revive` will load it back.** On 2026-11-20 every LaunchAgent (the watchdog too) was booted out by hand and stayed off nine days, because nothing was left to restart them. `scripts/orion-revive` (a minute's pass) now loads any wanted agent that is unloaded, honouring `services.json`, and alerts Discord after 3 failed passes.
- **Ollama.app cancels a polite quit** (`NSRunningApplication.terminate` and AppleScript `quit` both return "User canceled", 2026-11-29), and SIGTERM on `ollama serve` just makes the app respawn it. To stop it, force-terminate the app (that takes `serve` and the llama-server runners down too). `BackgroundServices.swift` `LiveOllama.quit()` does ask, wait 3 s, force.
- **The phone link's launchd label is not its bundle id.** It is an SMAppService login item, so launchd names it `application.com.nickmadaio.orion.link.<n>.<n>`, and `launchctl print/kickstart gui/<uid>/com.nickmadaio.orion.link` fails (exit 113). Probe it by process (`pgrep -x "ORION Link"`) and start it by opening the bundle. The watchdog had this wrong until 600ece3, so it reported the link down forever.
- **Service on/off state is `~/.openclaw/orion-controlled/services.json`** (`disabled` labels + `shutdown`), written by the app and read by the watchdog. Anything new that restarts an ORION helper must honour it, or it will undo the user's switch or a Full Shutdown.
- **A local primary model makes the gateway reject `--thinking low`.** On 2026-11-16 `agents.defaults.model.primary` moved from Haiku to `ollama/qwen3.5:9b` (reasoning off), and every app turn that sent "low" failed with "Thinking level \"low\" is not supported". The thinking policy (scripts/lib/thinking-policy.mjs, MobileCore/ThinkingPolicy.swift, the gate port) now sends "off" unless a non-local model is named. Changing the primary model also needs `docs/planning/v2/model-roles.seed.json` updated, or `orion-deploy` refuses on the contract check. Test any model-config change with the exact flags the apps pass.
- **This repo is PUBLIC and linked from Nick's resume.** Since 2026-11-10, `HANDOFF.md`, `NICK-TODO.md` and `docs/audits/*.md` (except README) are gitignored and local-only, because they quote his real messages, timetable and sleep. Keep writing them as before, but never `git add -f` them, and never resolve a merge conflict by keeping a deleted copy. CI's first step (`scripts/check-private-files.sh --fail`) fails if one is tracked, and `scripts/git-hooks/pre-push` refuses the push locally once Nick installs it (`cp scripts/git-hooks/pre-push "$(git rev-parse --git-common-dir)/hooks/"`). Either way, the fix is `git rm --cached` on the file, then push again. The same rule applies to any new file holding real conversations or calendar data.
- **/Applications/Safari.app is a symlink into the system cryptex on macOS 26.** Before 2026-11-04, `resolveApplication` skipped symlinks, so "open safari" and every browser action failed with "not found". Resolve symlinks, but only into Apple-owned roots.
- **Stage Manager ignores `defaults write com.apple.WindowManager GloballyEnabled` on macOS 26**, even after `killall WindowManager`. Toggle the Control Center AX checkbox instead (StageManagerToggle.swift).
- **The Mac bundle is built to native/Orion/.build/Orion.app**, not native/Orion/Orion.app. On 11-03 a `cp` from the wrong path ran right after `rm -rf /Applications/Orion.app`, and ORION was missing until it was copied again. Check that the source exists before you remove the installed copy.
- **Fake secrets in tests trip the CI secret scan and block deploys.** Build them at runtime instead ("sk" + "-…").
- **A merge can silently drop an import.** On 11-04 the bedtime merge lost `readFileSync`. `keptOpen` swallowed the ReferenceError in a try/catch and always answered "not kept". Run the touched script's tests after every conflict resolution.
- **Wall-clock tests fail at night.** orion-watch, check-in and delivery tests held messages for quiet hours at 01:30. Pin `ORION_NOW`.

- **The deployed OrionMacBridge release binary predates dim, quit_app and lock_screen.** On 2026-11-03 the 23:08 dim and 23:53 lockdown
  all failed with "Unknown native action" while the lockdown message said "locked the Mac"; and Nick's "Fine. Yes." at 22:09 reached the
  local model, which said "shutting down your apps" with no tool call. Fixed in code: yes routes to `orion-bedtime-shutdown run`, the lock
  falls back to Ctrl+Cmd+Q then `pmset displaysleepnow`, and a failed lock is never claimed. Rebuild the bridge (`swift build -c release`
  in native/OrionMacBridge) for dim and quit-app. The light reader (`orion-light`) found the M5 Pro's ambient light service
  (AppleSPUHIDDevice usage page 0xff00 usage 4) and read lux 0 with the lid closed; its thresholds are unchecked against a lit room.

- **"connected (no DDI)" on the iPhone means it's locked, not that the cable or build is bad.** devicectl install fails
  with CoreDeviceError 12040 ("developer disk image could not be mounted"); the real cause is nested underneath as 10003
  "device is still locked". Retrying while the phone stays locked never succeeds (25 tries on 2026-11-02). Have Nick
  unlock it and stay on the home screen, then install once.

- **One strict-grader run swings about 12 points on identical replies.** On 2026-11-01, run-1101085557 graded 80.6%.
  15 of its 17 PASS→FAIL flips had replies word-for-word identical to run-1101044137, which had graded 93.4%. Don't
  read a drop as a regression until you've compared replies. The orchestrator scratchpad `reconcile.py BASE NEW` keeps
  the baseline verdict for any item whose replies are identical, and lists only the flips where the reply changed.
- **The live gate tier's `{{now+Nm}}` times break the wording outside the evening.** At 08:00 a Sunday, items asked for
  "tonight at 8:30am", and the real calendar had none of the gym/study blocks the rubrics assume. That run's 9/20 was
  about half artifacts. Run the live tier on a weekday evening, and read the failures before you trust the number.

- **With `enableComputerControlActions` on, the SANDBOX gate's com-* items act on the real Mac.** The sandbox only swaps
  the calendar. On 2026-11-02 at 01:21, com-open-app-v/c made two real "Econ ideas" notes in Nick's Notes, and
  com-click-flow typed "hello" into whatever Safari had focused. After any gate run with control on, check Notes for
  the scenario titles and delete them. They go to Recently Deleted, so they can be recovered.

- **Gate focus items can wedge Orion.app and quit Nick's real apps.** On 2026-11-01 at 04:44, the gate started and stopped
  sessions every few seconds. Each start's distraction review quit CurseForge, and then the app stopped logging and
  answering ~/.openclaw/orion-session.sock ("Orion is not running") while the process stayed alive. An AppleScript
  quit hung. After every write run, check `node scripts/orion-session status` answers. If it doesn't, `kill` the app
  and `open -g /Applications/Orion.app`. Investigation notes: the orchestrator scratchpad WEDGE.md, and HANDOFF.
- **A full gate run leaves its focus sessions in `focus-history.jsonl`.** That file is in `REPORTED_LOGS`
  (evidence, never rewound), and the app writes it, not the gate. Run 1031202318 added 8 "abandoned" sessions
  lasting 2–9 s, which would count against Nick's focus stats. After a write run, back the file up to `.builds/`
  and remove the entries that ended inside the run window. `slips.jsonl` and `task-ledger.jsonl` likewise keep
  the gate's lines.
- **`orion-deploy` ships the plugin, not the scripts Orion.app runs.** The app's 5-minute LifeWatch tick
  (orion-watch, orion-awareness, orion-proactive → orion-checkin, orion-notify) runs the INSTALLED mirror at
  `~/.openclaw/orion-remote/scripts/`, not the repo. On 2026-10-31 wave 1 was deployed and its whole proactive loop
  (now.json, the ladder, the health and sleep work) was inert for an hour: the mirror dated from 10-25. After any
  scripts change, run `scripts/orion-remote-install` and check that `--status` says in sync. Then verify on the live
  side (e.g. `now.json` mtime), not from the diff.

- **Nothing restarts Ollama.** It runs as `Ollama.app`. It is not a login item and has no LaunchAgent,
  and `keepWarm` reloads models but never relaunches the server. On 2026-10-28 23:03 the app quit with no
  reboot and no crash report. Every turn after that failed with `stopReason: "error"`,
  `errorMessage: "Connection error."` and an empty reply, so Nick got silence and no alert. He noticed only
  on 10-30, after two messages. Before trusting a handoff's "live" claims, run
  `curl -s localhost:11434/api/ps`. Restart with `open -g -a Ollama`.

- **A spoken request can arrive as two turns.** The Mac app sends what it heard when Nick pauses, then the
  rest prefixed "(Continuing — my last message was cut off…)". Any per-message logic must read the
  stitched request (`local-routing.ts` CONTINUING/lastTurn) and must not act on a half that trails off.
  On 2026-10-15 the first half changed his day on its own, and the second half was read without the
  first.

- **`set -euo pipefail` + `grep`.** A `grep` that matches nothing exits 1 and
  kills the script mid-assignment. This silently made the ad-hoc warning path in
  `make_app_bundle.sh` unreachable. Use `|| true` on pipelines whose emptiness is
  a legitimate outcome.
- **Ad-hoc bundles print their requirement commented**: `# designated => cdhash
  H"..."`. Parsers must accept both spellings or they misreport the one case that
  matters.
- **Sparkle delegate callbacks arrive on the main thread.** `DispatchQueue.main.sync`
  inside one is an instant deadlock.
- **Sparkle installs on quit by default.** A menu-bar app that starts at login may
  never be quit, so the update downloads and silently never lands.
- **Whoop pagination returns 401 on page 2**, reproducibly, on a token that just
  served page 1. `WhoopClient` therefore fetches two fixed windows (7d and 35d)
  rather than following `next_token`. A data-fetch 401 must never clear the
  grant — renew and retry once first, because clearing it disconnects the user.
- **`log` is a shell builtin in this environment.** `log show ...` silently fails
  with "too many arguments" — any assertion built on it passes vacuously. Use
  `/usr/bin/log` explicitly. This invalidated a "no permission prompts appeared"
  test result and led to a wrong conclusion that the Keychain problem was solved.
- **A default-off bridge that can throw is not default-off.** The v2
  `system_status` adapter validated its contract *before* calling the legacy
  route and threw on a mismatch, so turning the flag on could refuse a call that
  works with it off — `system_status` declares `requiredArguments: []` and the
  validator rejects no unknown key, so an extra argument is a normal call. An
  observer that is allowed to fail the action is not an observer. Anything that
  should *deny* belongs in the validator and the permission profile, which
  already own that authority.
- **Claude Code updating mid-session kills Desktop access, and it looks like a
  macOS permissions problem.** On 2026-08-25 an auto-update replaced
  `~/Library/Application Support/Claude/claude-code/<version>/` while a session
  was running from the old one. macOS resolves the responsible process when
  granting access to a protected folder; the binary was gone, so `~/Desktop` and
  `~/Documents` started returning `Operation not permitted` while `~/ORION`,
  `~/.openclaw` and `/tmp` kept working. Full Disk Access was granted correctly
  the whole time and changing it does nothing. Diagnose with:

  ```bash
  ps -o comm= -p $(ps -o ppid= -p $$ | tr -d ' ')      # the binary you are running
  ls ~/Library/Application\ Support/Claude/claude-code/ # the versions that exist
  ```

  If the first is not in the second, restart Claude Code. Nothing is wrong with
  the files, and nothing is wrong with the permissions.
- **`tests/test_tts_daemon.py` fails intermittently under load.** It uses real
  sockets, `sleep(0.005)` polling and a 60 ms wall-clock deadline, so a busy
  machine can miss the window. Observed once in a normal run on 2026-08-24 and
  reproduced by running four copies of that file concurrently; 20+ other runs
  were clean. A full-suite failure you cannot reproduce is probably this rather
  than your change -- re-run before you go looking.
- **A consumer's tests must run over what the producer actually emits.** Phase
  32's fixtures were hand-built `Baseline` values with hand-chosen spreads, so
  23 of its 42 guards were unenforced and a defect in Phase 31 -- a quantised
  spread that rounded real variability to zero -- was invisible to both. Building
  a stand-in is how a test stops testing the seam. If module B consumes module
  A's output, at least some of B's fixtures must come from calling A.
- **Rounding a SPREAD fabricates certainty.** Quantising a value for display is
  honest; quantising the dispersion that decides whether something is unusual is
  not. A real spread of 14 minutes rounded to 0, a `max(spread, 1)` floor turned
  that into 1, and a fifteen-minute difference read as a crisis. Keep the
  precise dispersion for comparison and round only what a person reads -- and
  floor it on a quantity of the same kind, never a bare `1`.
- **Filter non-finite values at every entry point, not just the obvious one.**
  `baseline()` filtered NaN and infinity; `trainingLoad()` twenty lines below did
  not, and every `Int(someDouble)` downstream is a trap that crashes rather than
  refuses. `Int(Double.nan)` is a fatal error in Swift, not an exception.
- **A guard on a function is not a guard on the type.** Three separate findings
  in one review had the same shape: the rule was implemented, mutation-tested and
  correct, and the object it protected could still be built another way.
  `ReplyContext` validated its ids and nothing about where its permitted set came
  from; `revise()` cleared a draft's review while `dataclasses.replace` — the
  same API `revise()` calls — did not; every `Preview` invariant lived in the
  `preview()` function and nothing forced callers through it. If a property must
  hold, put it in `__post_init__` or bind it to a fingerprint of the content, and
  ask "what else constructs this?" before believing a mutation test.
- **`$` in a Python regex also matches before a trailing newline.** `"abc\n"`
  passes `re.match(r"^[a-z]+$", ...)`. Use `\Z` for anything that becomes a URL
  path, a filename or an identifier.
- **`json.dumps` defaults to `ensure_ascii=True`, which escapes astral characters
  as surrogate PAIRS.** So `"\U0001F600"` and the two-code-point lone-surrogate
  string encode identically — a real collision for any hash used as an
  authorization token, and lone surrogates arrive from `json.loads` of provider
  JSON. Use `ensure_ascii=False` and refuse unencodable text at the boundary.
  Also never pass `default=str` to a hash payload: it silently flattens any
  object, so a class with the right `__str__` collides with a real string.
- **`str.lower()` is a display transform, not a security normalization.** Python
  folds U+212A KELVIN SIGN to ASCII "k", so `nic\u212a@example.com` lowercases to
  `nick@example.com`. `backend/egress.py` already refuses non-ASCII hosts for
  this reason; anything comparing identifiers needs the same stance.
- **`allSatisfy` over an empty collection is true, in Swift and everywhere.** An
  assertion that a still-deferred feature "cannot have lost its tokens" passed
  when the token list was emptied, and one derived from the very list it checked
  was a tautology. Pin expected CONTENTS, not a property of the structure.
- **`(try? String(contentsOf:)) ?? ""` makes a grep pass on any file it cannot
  read.** A source chmod-ed to 000 with a forbidden token in it went green.
- **A same-length source edit can leave poisoned `.pyc` bytecode.** Python
  invalidates a cached `.pyc` on `(mtime, size)` with **one-second** mtime
  resolution. A mutation test that swaps a token for one of the same length --
  `RiskLevel.R3` to `RiskLevel.R2` -- leaves the file the same size, and
  restoring it inside the same second leaves the cached *mutated* bytecode
  looking valid. The next test run then silently executes the mutation. This
  produced a phantom failure in the full suite on 2026-08-26 that did not
  reproduce when the file was run alone, and the file on disk was correct the
  whole time. In the other direction it can make a mutation falsely appear
  CAUGHT, because the poisoned module fails a test that has nothing to do with
  the current edit. Any script that edits a source file, runs something, and
  restores it must set `PYTHONDONTWRITEBYTECODE=1` on the child. Diagnose with:

  ```bash
  find . -name '__pycache__' -type d -not -path './.venv/*' -exec rm -rf {} +
  ```

  If purging fixes it, nothing was ever wrong with the source.
- **Before changing a constant that appears in user-facing text, grep the tests
  for it.** `CameraPresence.sampleDuration` looked like a tuning knob — presence
  checking had failed 504 times out of 504 because 1.5 seconds has to cover both
  the camera warming up and the first frame arriving. Raising it to 4s broke
  `testTheDutyCycleIsUnderTwoPercentAsClaimed`, which asserts
  `sampleDuration / sampleInterval < 0.02`, because the disclosure states that
  number to the user. The privacy promise was not prose; it was checked. The
  right move was to revert and record the diagnosis, because verifying a camera
  fix needs a camera that delivers frames.
- **Check a writer's actual return vocabulary; do not guess it.** `orion-lock`
  was written to treat a status of `"applied"` as success. `changePermissionProfile`
  returns `changed | unchanged | rejected | stale | needs_approval` and never
  `applied`, so a SUCCESSFUL emergency lockdown would have been reported as a
  failure. Caught only by running it against a copy of the state file. Test a
  panic button before you need it.
- **launchd cannot read `~/Desktop`, and the way round it is to stop needing
  it.** A launchd job rooted under `~/Desktop` gets `getcwd: cannot access
  parent directories: Operation not permitted` plus `can't open input file`.
  That is why the TTS daemon stayed dead for nineteen days after being killed on
  2026-08-18 — nothing could restart it. **Solved for the remote bridge on
  2026-09-02** and the recipe generalises: install a COPY outside `~/Desktop`
  and point the agent at that. `scripts/orion-remote-install` puts one under
  `~/.openclaw/orion-remote` with `WorkingDirectory=~/.openclaw`, which is
  exactly how OpenClaw's own gateway agent has run for weeks. No TCC grant, no
  Full Disk Access, no fight. Verified running under launchd and verified
  restarting after `kill -9`. The same approach would revive the TTS daemon's
  agent, which is still uninstalled.
  The cost is that the copy is what executes: `--status` prints both
  fingerprints and says DRIFTED when they differ, and the installed `.env`
  carries only the two values the bridge needs rather than all eight. Start it the way
  `launchers/Choose Orion Voice.command` does, with `ORION_TTS_CLOUD_VOICE=1`, or
  it silently serves the local voice while logging `elevenlabs key found but not
  selected`.
- **A session can span a REBOOT, not just a day boundary.** On 2026-08-28 a
  session ran from 01:20 to 23:59, wrote its handoff at 00:00 on the 29th, and
  then resumed after the machine rebooted (`kern.boottime`: Aug 29 13:22) to make
  its commits on **2026-09-01**. Three different dates, all correct for what they
  stamp. Check `date` before every dated write, and when the document date and
  the commit date differ, say so in the entry — otherwise the next reader cannot
  tell an honest gap from a fabricated timestamp. `sysctl -n kern.boottime`
  tells you whether the machine restarted under you.
- **State the SCOPE of a parity result, not just its verdict.** Third instance of
  the self-verifying family, found 2026-09-01. `orion_v2_policy_check.py` reports
  "never more permissive than the live gate across 390 combinations" and its
  `baseline()` docstring honestly says it uses "the most ordinary request there
  is... no external data, nothing expired, nothing delegated." The check is
  correctly scoped; the INFERENCE drawn from it is not. Measured at
  `external_connected`: baseline gives 14 stricter / 0 deny, but
  `external_data_involved=True` gives **54 stricter / 25 DENY** -- including
  `browser_open_url`, `messages_send`, `calendar_event_add`, `file_delete` and
  every `self_*` action. 390 is 78 actions x 5 profiles at ONE point in a
  five-dimensional space. A headline that omits the fixed dimensions will be read
  as covering them.
- **`docs/` is not on the assistant read path, and a whole plan was lost in it.**
  `CLAUDE.md` routes to `HANDOFF.md`, `NICK-TODO.md`, `docs/planning/v2/HANDOFF.md`,
  the charter and the amendments. `docs/GAME_PLAN.md` -- a full architectural
  plan whose permission half shipped and whose architecture half did not -- is
  cited by nothing except a one-line directory listing in `README.md`. It was
  functionally unread for a month while a later plan rebuilt the machinery it
  argued for deleting. If a document is meant to be binding, it goes on the read
  path or it does not exist.
- **A mechanism that verifies itself against itself always passes.** Three of
  these were found in one batch on 2026-08-28, all three cited as evidence.
  `APPLIED_CHECKSUMS = {1: MIGRATIONS[0].checksum}` made "was this migration
  edited?" evaluate `x == x`, so changing a column type left the schema check at
  exit 0 and all 1,375 tests green. `is_wall_clock_free` built two IDENTICAL
  `Position` objects and asserted the key gave the same answer for both — true of
  `lambda _: 0` — with a docstring claiming they differed by a timestamp and that
  the check script used it; nothing imported it. And `MIGRATIONS` is generated
  from `SCHEMA`, so `drift()` compared the schema to a function of itself. Before
  believing a recorded value, ask where it was recorded FROM. A constant assigned
  at import from the thing it is meant to detect changes in records nothing.
- **Pin CONTENTS, not counts.** `TodaySection.allCases.count == 8` passed after
  deleting "priorities" and "action inbox" and substituting "Steps" and
  "Calories" — the metrics dashboard the manifest forbids. The same shape was
  live in `DesktopOnlySurface`, `CaptureSource`, `CaptureKind` and `SecureKey`,
  and in a `!rawValue.contains("private")` guard that a slot named
  `device_signing_key_material` walked straight past. A count cannot tell you the
  members are the ones you meant; an exact set can.
- **A recursive language needs a recursive scan.** `contentsOfDirectory` does not
  descend, but SwiftPM compiles subdirectories — so a deferred feature parked at
  `MobileCore/Remote/MacBridge.swift` was public, callable, compiled and green.
  Any source-scanning guard must enumerate, not list. (That file was deleted
  after the finding; `MobileCore/` has no subdirectories today, which is exactly
  the condition under which the flat scan looks correct again.)
- **A compiler guard only covers what the compiler can see.** "MobileCore imports
  no platform framework" was enforced by the iOS build, which catches
  platform-EXCLUSIVE frameworks like AppKit and UIKit. `SwiftUI`, `Security`,
  `UserNotifications`, `CryptoKit` and `CoreLocation` exist on both platforms, so
  they compiled cleanly while the check reported "no platform framework crept
  in". Those were precisely the frameworks the phase planned to add next.
- **A second constructor is a second door, and it is usually the unlocked one.**
  Already recorded below as "a guard on a function is not a guard on the type",
  and it recurred four more times in one batch: `adopt()` beside `register()`
  (no verifier at all, reaching `DeviceTrust.PAIRED` where `register` raises),
  `put()` beside `insert()` (no ownership refusal), `MemoryItem(...)` and
  `dataclasses.replace` beside `MemoryStore.remember` (no durability rule), and
  `Capture.classify(as:confidence:)` beside the classifier (a public setter that
  stamped `resolvedBy = .classifier` for whoever called it). When you write the
  guard, grep for every other path that builds or mutates the same thing.
- **Never truncate an identifier that is compared for equality.** `_key_id` was
  `f"key-{device_id}"[:127]` while `Identifier` permits 128 characters, so two
  device ids sharing 123 leading characters got the same `signing_key_id` — the
  value `rules.py` compares to bind a signature to its origin device. Hash it.
  The same rule caught `key_fingerprint`, which was `public_key[:12]` and so read
  `-----BEGIN P` for every PEM key in the Security Center.
- **A default is not a ceiling, and a lifetime is not a policy.** `issue()` used
  a caller-supplied `family_expires_at` unclamped against a 90-day absolute
  lifetime; `remember()` let a caller override working memory's 12-hour
  "never durable" lifetime by ten years. Clamp at the boundary, not only on the
  path you happened to test.
- **`compare_digest` refuses non-ASCII `str`.** Both `claim()` and `CsrfGuard`
  raised `TypeError` out of methods whose documented contract was a rejection —
  an attacker-chosen 500. Worse in the pairing case: it was the one wrong-nonce
  path that did NOT cancel, which made it a probe oracle. Encode both sides.
- **An empty filter must deny, not admit.** `wanted = {...} if classes else
  set(MemoryClass)` treated an empty allowlist as "no filter given" and returned
  every class. Distinguish `None` from empty.
- **A test that injects a timezone on a machine in that same timezone proves
  nothing.** Fourth member of the self-verifying family, found 2026-09-01.
  `CutoffDayKeys` computed the 4am day boundary in its INJECTED calendar's zone
  and rendered it with a static `DateFormatter` that set a locale and **no time
  zone** — so it rendered in the MACHINE's. Off by one whenever the two
  disagreed. Every test injected `America/New_York` on a machine that IS
  `America/New_York`, so 322 tests were blind to it, and it would have gone live
  the day Nick landed in London. The fix removed the formatter entirely
  (`CivilDay` has no instant to render); the regression test sweeps all 443
  zones, so it fails on any machine rather than only one in the wrong zone.
- **Foundation's `JSONEncoder` escapes forward slashes.** A stored zone reads
  `Europe\/London`. Legal JSON that every parser accepts — but a stored format
  here is a cross-language contract, and anything reaching for a substring
  instead of parsing (a grep, `orion-cron-deliver`'s `--match` regex) silently
  never matches. Two assertions in a first draft of the Phase 40 tests were
  wrong for exactly this reason.
- **`TimeZone(identifier:)` resolves far more than IANA zones, and round-tripping
  does not filter them.** `GMT+0500`, `EST`, `Zulu` and `Etc/GMT+5` all resolve
  AND all round-trip — each a fixed offset with no transition rules, right for
  half the year. `TimeZone(identifier: "UTC").identifier` answers `"GMT"`, so
  storing `UTC` means reading back a name nobody wrote. The only safe rule is
  membership in `knownTimeZoneIdentifiers`, whose 443 names all round-trip
  exactly. `IANAZone` in `SessionDomain/ZonedTime.swift` is the one place that
  decides this.
- **Foundation and ICU (node) canonicalise 47 zone names differently, in BOTH
  directions.** ICU spells it `America/Buenos_Aires` and has never heard of
  `America/Argentina/Buenos_Aires`; Foundation is the exact opposite. ICU
  rewrites Foundation's `America/Nuuk` to `America/Godthab` and `Asia/Kolkata`
  is unknown to Foundation while `Asia/Calcutta` is canonical there. The safe
  direction is asymmetric: **Foundation preserves everything ICU canonicalises,
  but not the reverse.** So a node script that writes a zone name for Swift to
  read must translate — `scripts/orion-timezone` carries the table and
  `run-location-contract-test.sh` proves it is still load-bearing.
- **`Calendar.date(from:)` is lenient, which breaks the obvious date
  validation.** 29 February 2026 does not fail; it rolls forward to 1 March. Ask
  the resulting date for its month's day-range and you are asking MARCH whether
  it has a 29th, which it does — so the check accepts every invalid date it was
  written to reject. Compare the components the calendar hands back.
- **`DateInterval.contains` is CLOSED at its end**, so it cannot express a
  half-open day boundary. Assert `interval.end == nextDay.start` instead.
- **A day is not 86,400 seconds.** Build a day's interval from the NEXT day's
  start, or a fall-back day loses its 25th hour and a spring-forward day gains
  one it does not have. Some zones have no midnight at all on their transition
  date (`America/Santiago` springs forward at 00:00), so construct via
  `startOfDay`, never by setting hour 0.
- **Two identical branches make the condition above them look load-bearing when
  it is not.** A mutation test on `TimeZonePolicy.verdict` survived because
  `if destination && onTime` and `if destination && !onTime` returned the same
  thing — so a comment claiming the device-zone reading was the crucial subtlety
  was simply false. If a mutation survives, suspect the CODE before adding a
  test to cover it: the fix was to collapse the branch and correct the comment.

- **Missing health data is not zero.** `SessionDomain/DayScore.swift` excludes
  absent inputs and redistributes their weight. Scoring a missing input as zero
  tells the user they had a bad day because a watch did not sync.
- **A to-do's order is its urgency, not its age or its list position (2026-11-04).** `day --todos`, `orion-tasks` and the morning
  brief rank with `scripts/lib/life/todo-rank.mjs` (his priority + how close the deadline is + coursework; days overdue are NOT a
  score: an 11-day-stale medium "finish resume" led every day because the planner only read overdue yes/no and kept list order, the
  brief sorted by due-soonest and never saw priority, and the rebuild keeps time order so a block laid first stayed first). A to-do
  ORION itself put on today and not started is ranked again each run. Breaks (`lib/life/day-breaks.mjs`, config `planBreaks`:
  break 15 min after 60 of work, never over 120, lunch/dinner windows, a transition before a class) are blocks tagged `autobreak`,
  re-laid each run; `--no-breaks` or `planBreaks.enabled:false` turns them off. Each booked to-do's reason is left in
  `plan-reasons.json` for "why is X first" (plugin `plan-why.ts`). Not done: the Swift `TodayPlanScheduler` (Plan tab) has its own
  priority+due sort and no breaks yet; it is a separate planner from this calendar one.

---

## Version control

**This repo has a remote as of 2026-08-20: `github.com/NickMadaio/orion`,
private.** Before that date nothing left the machine — no remote, no backup, and
the project lived in four folders that did not know about each other. They are
one tree now:

| Was | Is now |
|---|---|
| `~/Desktop/ORION` | repo root |
| `~/orionBrain` (Obsidian vault) | `var/brain/` |
| `~/orion-privacy` | `web/privacy/` |
| `~/Orion Controlled Test Workspace` | `tests/workspace/` |

The originals still exist on disk; they were copied, not moved. **The repo is
authoritative.** Editing `~/orionBrain` does not reach GitHub, and a session
that reads that folder is reading a stale fork of `var/brain/`.

Full workflow, including branch layout and the secret-scanning rules, is in
`.claude/skills/orion-git/SKILL.md`. Claude Code loads it as a skill; anything
else should just read the file.

### You may push and pull without asking

This reverses the rule that was in House rules below, which predates the remote
existing. `gh` is authenticated on this machine through the browser flow (set up
2026-08-20), so `git pull`, `git push`, and `git fetch` work with no token and no
prompt. Use them.

If auth breaks: `gh auth login` → GitHub.com → HTTPS → Yes → browser. Never a
personal access token in a URL or a config file.

What did not change: **the dirty tree is usually not yours.** Stage deliberately
with `git add <paths>` rather than `git add -A`, unless you have checked
`git log` and confirmed the whole tree is your work.

### Never rewrite published history

This was already a rule (see Versioning) and the remote makes it binding.
`CFBundleVersion` is `git rev-list --count HEAD` — run it to see the current
value. Sparkle offers an update only when that number goes up. Rewriting history makes
it go down, and every installed copy of Orion silently stops updating, with no
error and no symptom until someone notices they are months behind.

Banned on any pushed branch: `push --force`, `push --force-with-lease`,
`rebase`, `commit --amend`, `reset --hard` to an older commit, `filter-branch`.
If history genuinely has to change, that is a conversation with Nick.

---

## House rules

- **Committing and pushing is allowed** as of 2026-08-20 — see Version control
  above. The caution that came with the old rule still stands: something else in
  this repo commits on its own schedule (a commit landed 2026-08-18 22:11 that no
  session here authored), so check `git log` before assuming the tree is yours.
- **`git log` is not enough — `git fetch` too, and not only at the start.** Nick
  committed and pushed on 2026-08-20, moving `main` and switching the checkout
  from `orion-v2/phase-0-inventory`; one session did not notice until the 23rd.
  It happened again on 2026-09-01: a session checked `git log` at 01:20, worked
  for a full day against `1efd37c`, and only discovered four commits of Nick's
  own on `origin/main` when a push listed the remote heads. `git log` shows you
  the LOCAL ref, which is a snapshot of whenever you last fetched. Run
  `git fetch && git status -sb` at the start of a session and again before you
  branch, commit or merge.
- `.env`, `.env.save` and `.builds/openclaw.json.*` are untracked and must stay
  that way; run `orion_v2_secret_scan.py --history` before anything reaches the
  remote. Note it needs `--allowlist docs/planning/v2/secret-scan-allowlist.json` or
  it reports the reviewed fixtures as findings.
- The working tree usually has uncommitted changes that are not yours. Builds
  include them. A release must require a clean tree.
- Hooks are active (see `~/.claude/settings.json`): git-push review, doc
  blocking, auto-format, console.log audit.
- Prefer many small files over few large ones; 200–400 lines typical.
- Comments here explain *why*, especially why an obvious alternative was
  rejected. Match that; do not strip it.
