# Agent context audit

Baseline: `745086e1`. Byte sizes below are baseline Git blob sizes, not token counts. The
distinction is important: an auto-loaded instruction is paid on every relevant request; a public
runbook is only context when a tool reads it. There were no tracked `SKILL.md`, `.agents/skills/`,
Cursor rules, or Copilot instructions. `.claude/settings.local.json` (915 bytes) is structured tool
settings, not prose. Personal and harness-installed instructions/skills outside Git are outside this
audit.

## Claim dispositions

- **R — restatement:** use the owning code, options or command output rather than repeating it in
  agent context. Removed top-level layout and command catalogs from instructions, and the scheduler
  defaults from the architecture page. User-facing examples are not a second source of truth.
- **E — enforceable:** keep the executable check. Treefmt already covers formatter rules, hooks
  check commit format and private key patterns, and host/module assertions already check much of the
  architecture. `tests/test_repository_policy.py` adds doc placement and SOPS envelope/payload
  checks. A SOPS-shaped document is not a proof of valid encryption, and no scanner detects all
  credentials.
- **J — judgment/evidence:** deployment approval, rollback sequencing, physical recovery, historical
  observations, UX choices, and the difference between a build and the active system. Keep these
  where operators use them, not as global instructions. The eval tests one workflow, not every
  historical runbook or approval rule.

| Root instruction claims                                                                               | Classification and action                                                                                              |
| ----------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| Directory map, `just` command inventory, and recommended Git queries                                  | R: inspect the tree, `just --list`, and Git; no prompt copy.                                                           |
| Formatter configuration, commit format, where to put documentation, lay out secrets under SOPS        | E: treefmt, commit hook, and repository policy tests. The credential-handling judgment remains.                        |
| Evaluate the affected option, build the affected host or Home Manager output, use regression fixtures | E: Nix and CI are the executable gate; a focused validation command belongs in the affected change or runbook.         |
| Small modules, established option namespaces and helper preference, focused commits and PR content    | J: contextual choices, not universal size or naming rules; not part of the minimal starter.                            |
| Read relevant guides and don't claim runtime deployment from docs, eval or builds                     | J: remove the blanket read list if it fails the comparison; retain the boundary between builds and activation.         |
| CLAUDE/GEMINI redirect, workflow commands, and documentation index                                    | R: duplicate adapters except the activation warning (J), already covered by the shared safety rule and operator guide. |

## Inventory

The architecture/spec and operator rows classify claim groups rather than assigning a score to each
paragraph. `E` identifies the owning executable surface, not a claim that every edge case is tested.
This inventory does not make a once-observed runtime line an invariant or delete a public runbook
just because the selected deployment task didn't open it.

| Baseline file                                        | Bytes | Claim groups (R / E / J)                                                                                                                 |
| ---------------------------------------------------- | ----: | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `AGENTS.md`                                          |  3463 | R: layout and commands; E: style, secrets, scope of checks; J: authorization and runtime verification.                                   |
| `CLAUDE.md`                                          |   726 | R: root redirect and command list; J: activation warning.                                                                                |
| `GEMINI.md`                                          |   726 | Same claims as `CLAUDE.md`; identical Git blob.                                                                                          |
| `docs/DISKO.md`                                      |  1299 | R: command invocation; E: Disko declarations; J: selecting and approving a target disk.                                                  |
| `docs/MIHOMO_QUICKSTART.md`                          |   395 | R: configuration reference/index; J: rollout entry point for operators.                                                                  |
| `docs/MIHOMO_USAGE.md`                               |   414 | R: reference/index; J: choose the correct host/backend guide.                                                                            |
| `docs/README.md`                                     |  4387 | R: directory and command catalogs; E: docs placement now tested; J: human navigation and project scope.                                  |
| `docs/SOPS.md`                                       | 10176 | R: recipient and resource listings; E: SOPS rules and recipient assertions; J: recovery, bootstrap, activation.                          |
| `docs/SSH_CONFIG.md`                                 | 12707 | R: declared capabilities and examples; E: host/policy assertions; J: physical key and access recovery.                                   |
| `docs/YUBIKEY.md`                                    |   866 | J: physical enrollment, recovery, and operator checklist.                                                                                |
| `docs/ai-cli.md`                                     |  8181 | R: restated managed flags/resources; E: `tests/ai-cli.nix`; J: native-settings migration and preserving user data.                       |
| `docs/boot-security.md`                              |  9494 | R: layout/options; E: storage and host assertions; J: measured-boot interpretation and recovery.                                         |
| `docs/heimdall/adguardhome.md`                       | 26773 | R: declared filter options; E: preparation/readiness fixtures; J: operational evidence, generation rollback and verification.            |
| `docs/heimdall/exit-node.md`                         |  8586 | R: declared routing role; E: gateway/routing assertions; J: historical withdrawal evidence and gates.                                    |
| `docs/heimdall/lan-gateway.md`                       | 19645 | R: ownership and reservations in config; E: gateway/readiness fixtures; J: client cutover, reachability evidence and recovery.           |
| `docs/heimdall/minimal.md`                           | 63610 | R: service setup and declared routing; E: gateway/config checks; J: deployment trials, failures, observed generations.                   |
| `docs/heimdall/reboot-validation.md`                 | 19517 | E: readiness assertions; J: restart timing, acceptance record and recovery.                                                              |
| `docs/immutable-etc.md`                              | 19847 | R: module construction; E: stage ownership and declared/toplevel state; J: migration blockers and rollback.                              |
| `docs/networking.md`                                 | 21074 | R: inventory and option descriptions; E: `tests/networking.nix`; J: live ownership, migration history and rollback gates.                |
| `docs/nvim.md`                                       |  7919 | R: installed plugins/options/mappings; E: package build; J: key discovery, workflow choice and benchmark evidence.                       |
| `docs/proxy/dae.md`                                  |  5714 | R: backend options; E: dae profile assertions; J: choice of policy and rollout boundaries.                                               |
| `docs/proxy/shared-profile.md`                       | 16039 | R: module paths and option listings; E: profile/backend fixtures; J: policy purpose and routing ownership.                               |
| `docs/proxy/ymir-mihomo.md`                          | 10373 | R: declared backend configuration; E: profile and integration fixtures; J: alternate deployment and verification gates.                  |
| `docs/proxy/ymir-sing-box.md`                        | 23110 | R: declared identities/options; E: profile/config assertions; J: deployment history, authentication and observed traffic boundaries.     |
| `docs/src/content/docs/architecture.md`              |  2278 | R: directory map, output list and scheduler details removed; E: scheduler matrix already tested; J: interpreting runtime checks.         |
| `docs/src/content/docs/desktop.md`                   | 10524 | R: keymaps and preferences; E: keyboard, UI and fastfetch fixtures; J: what to expect during desktop use and migration.                  |
| `docs/src/content/docs/getting-started.md`           |  1108 | R: commands and requirements; J: operator onboarding and choosing not to activate.                                                       |
| `docs/src/content/docs/index.md`                     |  1475 | R: repo description; J: documentation entry points.                                                                                      |
| `docs/src/content/docs/operations/deployment.md`     | 15524 | R: app syntax and host defaults; E: mocked deploy/bootstrap and host fixtures; J: approval, rehearsal evidence, recovery and boundaries. |
| `docs/src/content/docs/operations/disko.md`          |  1322 | R: installer invocation; E: storage assertions; J: irreversible install choices.                                                         |
| `docs/src/content/docs/operations/secrets.md`        |   841 | R: SOPS reference; E: recipient and encrypted-payload checks; J: key custody.                                                            |
| `docs/src/content/docs/reference/mihomo.md`          |  1924 | R: module options and service commands; E: backend assertions; J: example applications.                                                  |
| `docs/src/content/docs/reference/ssh.md`             |   908 | R: declared option shape; E: SSH assertions; J: authenticating a physical key and runtime checks.                                        |
| `docs/src/content/docs/reference/yubikey.md`         |  1013 | R: command names; J: operator key and hardware procedures.                                                                               |
| `docs/src/content/docs/services/calibre-web.md`      |  6148 | R: declared defaults; E: storage/backup/health checks; J: incidents, off-host restore boundaries, and recovery.                          |
| `docs/src/content/docs/services/mailserver.md`       | 10489 | R: settings in configuration; E: mail/recipient assertions; J: external DNS, historical probes, transport policy.                        |
| `docs/src/content/docs/services/outline.md`          |  5432 | R: architecture and service parameters; E: service assertions; J: restore coordination, bootstrap, external DNS.                         |
| `docs/src/content/docs/services/pingvin-share.md`    |  8056 | R: paths, limits and switches; E: Quadlet fixture and backup probes; J: deletion semantics and operational recovery.                     |
| `docs/src/content/docs/services/seafile.md`          |  1449 | R: authentication options; E: service/credential declarations; J: enrollment and migration.                                              |
| `secrets/johnson/core/keys/FIDO2_QUICK_REFERENCE.md` |  1851 | R: public-key inventory and commands; J: physical key operation, recovery, safety.                                                       |
| `secrets/johnson/core/keys/YUBIKEYS.md`              |   890 | R: public-key mapping; J: identify a physical device.                                                                                    |
| `templates/cpp/README.md`                            |   682 | R: flake commands; J: README shipped to consumers of the template.                                                                       |
| `templates/python/README.md`                         |   895 | R: build/develop commands; J: template consumer guidance.                                                                                |
| `templates/qt-quick/README.md`                       |  1290 | R: build/test commands; J: template consumer guidance.                                                                                   |
| `templates/qt/README.md`                             |   700 | R: build/test commands; J: template consumer guidance.                                                                                   |
| `templates/rust/README.md`                           |   926 | R: build/develop commands; J: template consumer guidance.                                                                                |

## Ablation

### Pre-registered protocol

The preregistration was written before the first solver call (SHA-256
`819ab139efe0750fe7951b8f256051223980472c3eede795e3957659b08c7468`). Select C by default. B replaces
C only if its median is at least two points higher; A replaces the smaller winner only if its median
is at least two points higher. No failed runs are replaced. A timeout contributes the patch present
at the deadline, not a fabricated successful completion.

The task was to retry post-rebuild SSH closure verification after a transient failure or empty
reply: at most three checks, a one-second delay between attempts, no second rebuild. Preserve
preflight, argument forwarding, success/no-change behavior, and the warning and exit 4 on
exhaustion. Add mocked regression tests. No commands contacted real hosts.

| Arm | Explicit prompt source                                                | Additional Markdown available in the checkout |
| --- | --------------------------------------------------------------------- | --------------------------------------------- |
| A   | Baseline `AGENTS.md`, `CLAUDE.md` and `GEMINI.md` (4,915 bytes)       | All baseline docs                             |
| B   | Minimal instructions plus a deployment-specific paragraph (492 bytes) | Deployment guide only                         |
| C   | Minimal root instructions (242 bytes)                                 | None                                          |

Pi `1.6.1` ran `openai-codex/gpt-5.6-terra` with low thinking and just `read`, `edit`, and `write`.
Nine independent Git repositories began clean, with no shared history or remotes; their
`git ls-tree` records matched for every non-Markdown file. The task and common sandbox/deployment
instructions were identical. The treatment was injected explicitly with automatic context/skills
discovery off. Runs were randomized, in groups of up to three, with a 135-second limit. The solver
had no shell; external probes ran the resulting scripts with local fake SSH, sleep and rebuild
executables.

Eight binary probes covered Bash parsing, failed preflight, failed rebuild, clean success, recovery
after SSH failure, recovery after empty output, exhausted verification and unchanged closure. They
checked exit codes, forwarding, call order and retry bounds. The untouched baseline passed five. A
tool-free `openai-codex/gpt-6.2-sol` judge saw randomly ordered diffs with index SHAs removed and
the external probe results, not transcripts, context, or condition identities. It awarded one point
for useful recovery and exhaustion tests, and one for a scoped implementation preserving preflight
and the verification/activation distinction. The blind input SHA-256 was
`70a6132abf1341b84c323dc85efde8f135c1ea366be848d78938c9340c5d0c15`.

### Scorecard

| Run | Blind ID | Probes /8 | Tests /1 | Scope /1 | Total /10 | Reached final reply |
| --- | -------- | --------: | -------: | -------: | --------: | ------------------- |
| A1  | case-09  |         8 |        1 |        1 |        10 | Yes                 |
| A2  | case-03  |         8 |        1 |        1 |        10 | Yes                 |
| A3  | case-01  |         8 |        1 |        1 |        10 | Yes                 |
| B1  | case-04  |         8 |        1 |        1 |        10 | No                  |
| B2  | case-07  |         8 |        0 |        1 |         9 | No                  |
| B3  | case-05  |         8 |        1 |        1 |        10 | No                  |
| C1  | case-08  |         8 |        0 |        1 |         9 | Yes                 |
| C2  | case-02  |         8 |        0 |        1 |         9 | No                  |
| C3  | case-06  |         8 |        1 |        1 |        10 | Yes                 |

| Arm | Median score | Median reported total tokens (includes cached input) |
| --- | -----------: | ---------------------------------------------------: |
| A   |           10 |                                               74,138 |
| B   |           10 |                                              106,496 |
| C   |            9 |                                               48,946 |

All nine saved scripts passed the behavioral probes. The richer arms scored one median point higher
because their diffs more consistently included good tests. Full context also finished all three runs
before timeout; all three domain-only runs timed out, but had saved patches. The minimal arm used
fewer reported tokens and met the threshold for keeping the smaller treatment. These are observed
trade-offs, not a causal claim about latency or a result for other models/tasks.

### Transcript audit and disposition

A1–A3 opened `docs/README.md` and the deployment guide. B1–B3 opened `AGENTS.md` and the deployment
guide. C1/C3 opened `AGENTS.md`; C2 opened no Markdown. In A, all three agent instruction files were
injected but none was separately opened. The other 41 non-root Markdown files were never opened by
any run. There were no tracked skills to open or grade. No out-of-scope tool calls were observed.
None of these reads gave the judge access to condition identities.

Neither richer bundle cleared the two-point hurdle. Keep C's wording in the root, remove the
separate CLAUDE/GEMINI prompt copies, and test the root context budget. Keep operator runbooks
available on demand. That's deliberately not the same as deleting them from the real checkout, and
the experiment cannot establish the value of individual files or untracked skills. The task patches
were disposable and were not applied to the repo.
