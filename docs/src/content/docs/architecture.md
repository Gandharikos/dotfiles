---
title: Architecture
description: How the repository is organized.
---

Use `nix flake show` to discover the current outputs. For behavior that differs by host, evaluate
the option on that host rather than inferring it from a shared module. Repository assertions live in
`tests/`; for example, `tests/scheduler.nix` checks the scheduler across host profiles.

Evaluation does not establish runtime state. After an authorized workstation switch, check
`systemctl status scx_loader` and `/sys/kernel/sched_ext/state` to verify the active scheduler.
