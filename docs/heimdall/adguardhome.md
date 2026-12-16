# Heimdall: AdGuard Home before sing-box DNS

## Scope and ownership

The declared StevenBlack list now includes **social**. The deployment recorded below used
ads/tracking plus **fakenews, gambling and porn**, without social. **Generation 26** was retained at
`2026-11-25T22:02:52Z`, adding the requested **anti-AD Chinese advertising/tracking DNS list**
alongside the existing StevenBlack list. Runtime/profile/boot default match:
`/nix/store/d409zd9f6rq3kh658xac78kjp5i9sjdx-nixos-system-heimdall-26.11.20261111.d4f25a3`. The
generation-25 short-name repair is retained: it disables system-hosts import and explicitly maps the
exact short name `heimdall` to `.2`, avoiding export of the gateway's `127.0.0.2` hosts entry. LAN
A/AAAA, filtering, HTTPS, preservation and native ExitDNS checks passed; see the
[short-name deployment record](lan-gateway.md#generation-25--scoped-short-name-dns-repair).
Generations 25/26 have not been reboot-tested. Generation 24 booted at `2026-11-25T18:42:11Z`; its
LAN gate waited about three seconds, then AdGuard and both panels started without manual
intervention or automatic retries. DNS, filtering, HTTPS, selectors and identity checks passed. This
follows generation 23's earlier `.2:53` bind failure and one automatic retry. No newer proxy nodes
or proxy subscription URL were deployed. See the
[restart and scoped deployment record](reboot-validation.md). Deployment evidence is recorded below;
declarations alone are not proof of activation.

```text
LAN DHCP DNS 192.168.8.2:53 -> AdGuard Home -> sing-box 127.0.0.1:1053
Host resolved stub        -> AdGuard Home 127.0.0.1:53 -> sing-box
Native tailscaled ExitDNS -> Flint 192.168.8.1 (real addresses, unchanged)
```

AdGuard replaces resolved's extra LAN listener, not sing-box's internal resolver. The profile's
Fake-IP, selectors, encrypted game policy and embedded Tailnet identity remain unchanged. AdGuard
caching is disabled to leave mapping/cache lifetime with sing-box. There is no unfiltered fallback
resolver. Private reverse lookups/runtime rDNS discovery are disabled to avoid an OS-resolver loop.

Only IPv4 `192.168.8.0/24` arriving on `enp2s0` is admitted. The `ip heimdall-dns` prerouting NAT
chain redirects TCP/UDP port 53 passing through Heimdall to `.2:53`, before TUN hijacking. It does
not capture host-originated bootstrap DNS, native Tailnet exit traffic, same-L2 requests directly to
Flint/other LAN DNS servers, DoH/DoT, VPNs or Private Relay. This is domain filtering, not a content
classifier or tamper-proof parental control; same-domain ads/video ads can remain. DHCP stays on
Flint. No IPv6 gateway, public resolver or new trusted interface is introduced.

## Module ownership

The reusable preset lives in `modules/nixos/networking/adguardhome.nix`, discovered by the existing
network-module scanner. `dot.networking.adguardhome.enable` defaults to false. `usersFile` is an
absolute runtime JSON credential path outside the Nix store. Public pinned seeds use either the
backward-compatible `seedFile` for a single filter or `seedFiles`, an attribute set mapping positive
filter IDs to seed paths. The two options are mutually exclusive; IDs must be unique and the map
must cover exactly the declared filters. It reuses upstream `services.adguardhome`; configure
listeners, upstreams and filter subscriptions through that namespace, not duplicate wrapper options.

The shared module owns authentication injection, initial cache preparation, service safety defaults,
filtering defaults and local retention. It does not assume sing-box, SOPS, a LAN subnet, interface,
DNS port, HTTP port or Tailnet exposure. It requires explicit DNS binds/upstreams and a loopback
HTTP address. Hosts own credential provisioning and its service ordering.

`hosts/heimdall/adguardhome.nix` retains the exact subscription/seed selection, SOPS bindings, cache
policy for Fake-IP, LAN/upstream addresses, resolved override, DNS NAT chain, dependencies and
Tailnet Serve unit. `scripts/adguardhome-prepare.py` remains the common runtime helper. Existing
addresses, credentials and exposure remain unchanged. The original extraction preserved filter ID
and variant; generation 26 adds ID 3 without replacing ID 2.

Validation froze the repository source path for both evaluations, avoiding irrelevant whole-source
store-path churn. Before/after AdGuard settings, generated units (AdGuard, its UI, sing-box,
tailscaled and resolved), DNS settings, firewall/NAT tables and SOPS declarations were identical.
Standalone tests exercise non-Heimdall ports/upstreams without sing-box/SOPS, disabled-module
inertness and rejection of missing/unsafe credentials, seeds, filter IDs and listeners. These checks
run in the default regression suite. The extraction was initially prepared without activation, then
deployed with the readiness fix in generation 23 below. Whole-source store-path changes did restart
sing-box and AdGuard during that deployment; semantic equivalence is not a promise of restart-free
activation.

## Filtering and persistence

- Base subscription (ID 1):
  <https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/fakenews-gambling-porn-social/hosts>.
  This includes base ads/tracking plus fakenews, gambling, porn and social; no redundant base list.
  `networking.stevenblack` stays disabled: that option manages `/etc/hosts`, not AGH's subscription.
  Filtering remains owned by AdGuard, before Fake-IP resolution.
- Chinese supplement (ID 2): <https://anti-ad.net/easylist.txt>, the upstream's **AdGuard Home DNS**
  format, not its browser AdGuard URL-filtering variant. Its offline seed is pinned to anti-AD
  commit `25025b31a086b7d1c6226795966aaf2f9251430c`, hash
  `sha256-qE8F4QSt2mFw2+77QJX5JlcSCAoDHEtXz2v41IpWRSY=`. No additional Chinese lists are stacked.
  Anti-AD itself aggregates sources and includes allow rules; those can override blocking rules
  under AdGuard's normal precedence. Rule counts overlap and are not unique-domain totals.
- Official AdGuard DNS filter (ID 3):
  <https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt>. The offline seed is pinned
  to the same asset in AdguardTeam/HostlistsRegistry. Use DNS-compatible lists here: browser
  cosmetic selectors and request-path rules cannot be enforced by a DNS server.
- OISD NSFW (ID 4): <https://nsfw.oisd.nl/>. The offline seed uses the full `abp_nsfw.txt` list from
  `sjhgvr/oisd`. Coverage follows upstream.
- AdGuard refreshes every 24 hours. The initial file is pinned to commit
  `81f6c19b6ae322732879d119e5cbdd8f8bf6c52c` with a fixed hash in Nix, so cold startup does not need
  to download its protection list. On first start with sequential IDs, existing caches for IDs in
  `seedFiles` are moved to `$STATE_DIRECTORY/filter-cache-before-sequential-ids/` before seeding.
  Unconfigured IDs are left alone. The backup's `complete` marker prevents reseeding on later
  restarts. To roll back to the previous IDs, stop AdGuard, move the newly seeded cache files aside,
  restore the backed-up `.txt` files to `data/filters/`, and remove the marker before switching
  back. Do not delete user rules or the state directory.
- Each declared filter has an independently seeded `<ID>.txt` cache. The helper validates every seed
  mapping before publication, atomically initializes absent/empty caches with fresh mtimes, and
  preserves nonempty caches, including downloaded updates. All configured lists can start offline;
  credentials remain runtime-only and UI-managed user rules/exceptions are preserved.
- The public subscriptions are moving upstream lists, not immutable policy guarantees. Failed
  refreshes and false positives need monitoring. Use narrow domain exceptions, not broad provider
  IP/port bypasses. Before this addition, the operator reported completing the requested game, login
  and payment checks with generally satisfactory results and considered development basically
  complete. This is user-reported acceptance of the preceding configuration, not proof that every
  application or future filter update is free of false positives.
- Query logs and statistics stay local, retained for 24 hours. Cloud parental/safe-browsing checks
  are disabled. Administrators can see LAN query metadata in the authenticated UI.
- Mutable settings preserve UI-managed user rules/exceptions. Nix-owned upstreams/list/protection
  defaults and Heimdall's exact-name rewrite list are reapplied at service start. Edit the declared
  rewrite list rather than expecting UI-only additions to that list to survive a restart.
  Authentication is injected after the Nix merge from a systemd credential; hashes and plaintext
  passwords never enter the Nix store.

### Reddit and X DNS exceptions

Heimdall declares `reddit.com`, `redd.it`, `redditstatic.com`, `redditmedia.com`, `x.com`,
`twitter.com`, `twimg.com`, `t.co` and `twttr.com` DNS exceptions (including subdomains, covering
both web and iOS/mobile X clients such as `api.twitter.com`, `api-stream.twitter.com`,
`abs.twimg.com`, `pbs.twimg.com` and `t.co` links) in `hosts/heimdall/adguardhome.nix`. The launch
helper adopts matching rules previously installed through the API, replaces its marked block on
startup, and preserves unrelated custom rules. Edit the Nix declaration, not the marked block in the
UI. Removing an exception from the declaration removes its rule at the next startup. All four filter
subscriptions remain enabled.

## Chinese filter deployment — generation 26

The scoped build exactly reproduced generation 25 before adding the second list and the compatible
multi-seed preset/helper. Only the AdGuard unit changed; all secret declarations, other units,
resolved and firewall settings matched. It did not activate HEAD's paused proxy node/URL changes.

Default regressions passed (91 Python tests, 5 skips, plus Nix checks). Unit tests cover legacy and
multi-seed initialization, preserved updated caches/user rules, empty-cache repair and invalid ID,
seed coverage/path/file rejection before publication. The real AdGuard 0.107.79 binary passed config
validation and the extended isolated-network test with both actual pinned lists. The latter uses
`ADGUARDHOME_TEST_FILTER_SEEDS` as a JSON ID-to-public-seed-path map alongside
`ADGUARDHOME_TEST_BINARY` when running `tests/test_adguardhome_shortname.py` under `unshare --net`.

A ten-minute independent rollback protected activation, including a root-only mutable-config backup
and removal of newly seeded cache 3 on rollback. Only AdGuard was planned to stop/start, with its
normal dependent Serve recovery. Eir/ymir/tyr UDP/TCP tests passed for Chinese tracking samples
`adash.m.taobao.com` and `applog.uc.cn` (A/AAAA blocked), existing category blocks, Fake-IP/domestic
DNS and representative shopping/payment/login/game domains. Eir also verified routed external-53
interception and the short-name repair. Google/Baidu returned 204/200 from all three clients; both
panels and authenticated/unauthenticated API gates passed. Native ExitDNS remained real-IP. These
probes did not perform transactions or replay the user's application tests.

Authenticated runtime status reported **166,905 rules for ID 2** and **97,166 for ID 3**. Existing
cache 2's contents and mtime were unchanged, as were all other AdGuard settings, proxy JSON,
selectors/mode, both identities and sing-box/native tailscaled PIDs. Retention caused no further
restarts; the timer was cancelled and private backups/snapshots were removed. The boot default was
verified against generation 26's init; no units were failed. A host-side GET of the public anti-AD
distribution returned HTTP 200, which checks present reachability, not future scheduled refreshes.

Records remain under `/private/tmp/heimdall-adguard-chinese/` and remote
`/var/tmp/heimdall-adguard-chinese-upload/`. Generation 25 is the pre-Chinese-list fallback. No
whole host reboot, router change, proxy subscription repair, node deployment or IPv6 change
occurred.

## Management and credentials

UI: `https://heimdall.tail2cfd9e.ts.net:8443/`, proxied to loopback `127.0.0.1:3000` by native
Tailscale Serve. The existing sing-box UI on HTTPS 443 is independent. No Funnel, LAN UI opening,
profiling endpoint or plaintext DoH listener is enabled. The UI unit waits for native tailscaled
Running and owns only the root handler on 8443; it never resets other Serve mappings.

Administrator: `johnson`. A new random password and its bcrypt hash are encrypted in
`secrets/services/adguardhome.yaml`, scoped to the operator's age/PGP keys and Heimdall only. Do not
reuse or disclose the proxy controller token. The operator can retrieve the password in a private
trusted SSH terminal with `sudo cat /run/secrets/adguardhome_admin_password`; do not paste it into
chat, logs or command arguments. Only root can read that recovery secret; the service receives only
the users/hash JSON through `LoadCredential`. Password changes must update SOPS; startup
deliberately reapplies those credentials rather than accepting a conflicting UI-only change.

## Validation and rollback

Before activation: build/check the real AGH configuration, test preparation failure paths, validate
nft syntax and SOPS access, record the previous generation and private proxy/selector snapshot,
inspect the restart plan, and arm an independent rollback. Activation replaces the DNS owner and may
restart sing-box because the shared source path changes. Preserve all identity/state directories.

Verify LAN UDP and TCP DNS, ads/porn A and AAAA blocking, legitimate/Fake-IP/Tailnet answers, routed
external port-53 interception, HTTPS, controller auth and unchanged selectors/identities. Check
native ExitDNS separately for real answers. Confirm the pinned list loaded without an initial
network refresh and authenticated UI works while unauthenticated API access is rejected. Check
listener/firewall scope; active service status alone is insufficient.

Rollback the entire generation, restoring resolved's LAN listener and original upstream and removing
only the owned DNS NAT chain and Serve 8443 handler. **Restart systemd-resolved after changing its
extra listeners**: during this migration, reload alone left its UDP stub bound incorrectly and
`127.0.0.53:53` UDP refused queries; restarting restored both UDP and TCP. Include this restart in
the independent rollback script, not only the forward deployment. Do not merely stop AdGuard: that
would leave host/LAN DNS pointing at a dead listener. Preserve `/var/lib/AdGuardHome` for diagnosis.
Flint/client DHCP settings are unchanged, so this rollback does not require a lease migration.

## Read-only subscription diagnosis after generation 23

The boot-time sing-box subscription job ran at `2026-11-25T02:18:14Z` and logged the redacted
"Direct subscription refresh failed; retained the previous nodes and config" error at 02:18:16. The
later inspection exposed `ExecMainStatus=1` alongside `Result=success` after activation; do not
interpret the latter alone as evidence of a successful refresh. Likewise, `generate` rewrites the
validated cache/seed marker on core startup, so their new modification times do not prove an online
subscription update.

A bounded download-only diagnosis used the deployed curl, physical `enp2s0` binding, AliDNS DoH,
user agent, sing-box user/capabilities and runtime credential delivery. The public Baidu control
returned HTTP 200. The existing private subscription request reproduced **curl exit 22 / HTTP 403
after one redirect**, in about 1.34 seconds. Only numeric diagnostics were emitted: neither the URL,
raw error text nor response content was logged. The response was discarded without publishing or
converting nodes. Runtime configuration and subscription-cache hashes, plus sing-box/tailscaled/
AdGuard PIDs, stayed unchanged.

This narrows the current failure to an HTTP denial on the subscription redirect chain, not a generic
curl/physical-interface/DoH outage. It does not establish whether credentials, provider policy,
source IP, user agent or an intermediary caused the denial, nor prove every historical failure had
the same cause. No URL replacement, proxy-download fallback, timer change or service restart was
performed. The operator should verify subscription validity privately before changing SOPS; never
paste the URL/token into chat. Subscription repair remains outstanding.

## Readiness fix and module extraction — generation 23

The user approved the maintenance window. Default regressions and the remote toplevel build passed;
the candidate was protected by `/run/heimdall-readiness-candidate` until permanent retention. Dry
activation limited the stop/start set to sing-box, its Serve unit, AdGuard and SOPS installation.
Native tailscaled did not restart. An independent systemd dry-activation check passed, and a
ten-minute rollback to generation 22 was armed before test activation. The rollback restores the
profile/configuration and explicitly restarts resolved. LAN SSH remained available independently of
the proxy. Native Tailnet SSH requested interactive reauthentication and was not used as a verified
recovery path; no trust/authentication checks were bypassed.

- The proxy Serve unit now runs the bounded readiness helper, uses a 120-second startup timeout, and
  retries failures after 30 seconds. Its deployed state was active/success with zero automatic
  retries. Native tailscaled was already Running during activation: this does not exercise the next
  cold-boot race or prove arbitrary delayed-network recovery.
- One initial embedded-Tailnet DNS lookup returned NXDOMAIN; the bounded probe retried and passed.
  This separate embedded-endpoint readiness issue remains unresolved. Host loopback and resolved
  stub UDP/TCP checks then passed without needing to restart resolved manually.
- Eir and ymir passed LAN UDP/TCP filtering (ads/porn/fakenews/gambling A and AAAA), Google/Facebook
  Fake-IP, Baidu real-IP and native Tailnet-name checks. Eir's routed external `1.1.1.1:53` probes
  were filtered. Both clients returned Google 204 and Baidu 200 over their `.2` gateway. Ymir's
  generic resolved lookup presented the blocked name as no address records; direct wire probes
  confirmed the configured null-IP answers over both protocols.
- Both panels passed external HTTPS checks, with unauthenticated APIs rejected as 401. Private
  authenticated AdGuard checks passed locally and through Tailnet HTTPS, with 166,905 rules under
  filter ID 2 and unchanged upstream/cache/fallback settings.
- Private comparisons confirmed identical proxy JSON, all manual selectors, mode, native/embedded
  identities and native daemon PID. Serve 443 and 8443 mappings were preserved, with no Funnel.
  Native ExitDNS returned public non-Fake-IP A answers for Google/Baidu. Google AAAA returned
  NOERROR with no answers; no IPv6 exit-connectivity claim is made. Table 52 and priority 5100/table
  2023 remained, with no physical IPv6 default route.
- Permanent retention at `2026-11-25T02:27:05Z` created generation 23 without restarting the three
  daemons again. Verification passed, the rollback timer was cancelled, and no failed units
  remained. The system profile protects the closure; private snapshots and the temporary candidate
  GC root were removed afterward.

No second reboot, proxy-failure injection, actual gameplay, cellular exit acceptance or subscription
refresh repair was performed. Generation 22 remains the filtered rollback baseline:
`/nix/store/n9vjpkwpj4a136xv2rsc2l0vbz0y33bn-nixos-system-heimdall-26.11.20261111.d4f25a3`. Records:
`/private/tmp/heimdall-readiness/`, `/run/heimdall-readiness-deploy/` and
`/var/tmp/heimdall-readiness-{activate,retain}.log`.

## Post-restart check — generation 22

Heimdall booted at `2026-11-25T01:59:06Z`. The booted and running closures both match generation 22;
this did not activate the later module extraction. LAN address `.2/24`, default gateway `.1` and
`enp2s0` returned, with a 2500 Mb/s full-duplex physical link. This observes the host link, not the
switch's internal configuration. Networkd, resolved, native Tailscale, sing-box, AdGuard and the
AdGuard Serve unit recovered without manual starts.

The sing-box Serve unit failed at 01:59:15 with `unexpected state: NoState`; only HTTPS 8443 was
published. After confirming native tailscaled was Running, starting just
`sing-box-tailnet-webui.service` restored 443 without changing 8443. Sing-box, tailscaled and
AdGuard PIDs stayed unchanged during this recovery; no failed units remained. The shared-unit
readiness/retry fix and mocked tests were prepared but not yet deployed at this checkpoint (see
subsequent generation 23 above). This is a successful gateway/DNS restart with a manually recovered
management panel, not complete unattended startup acceptance.

Post-recovery checks:

- Host resolved returned domestic real addresses, Google Fake-IP and null-IP ad blocking.
- Eir's public route used `.2` through `en0`. LAN UDP/TCP queries retained Google Fake-IP, Baidu
  real-IP and Heimdall's native Tailnet address. Ads/porn/fakenews/gambling samples were blocked for
  A and AAAA. Routed queries addressed to `1.1.1.1:53` were also filtered over UDP/TCP.
- Host HTTPS returned Google 204 and Baidu 200; eir's direct LAN Google probe returned 204. Tailnet
  sing-box UI returned 200, and AdGuard's login page returned 200 after following its redirect. Both
  unauthenticated API probes returned 401; authenticated API access was not retested.
- Native table 52 and LAN priority 5100/table 2023 remained, and no IPv6 default route was present.
- The subscription timer was scheduled, but its service had not run in this boot. Its empty start
  timestamp means `Result=success` is not evidence of an actual refresh. No refresh/core restart was
  forced during this check.

Default regressions passed for the prepared readiness fix. No fault injection, second reboot, actual
gameplay, native ExitDNS/exit forwarding or full filter false-positive acceptance was performed. A
separate guarded deployment and subsequent startup test remain necessary.

## Expanded subscription — generation 22

- Regressions, build and dry activation passed. A separate ten-minute generation-21 rollback was
  armed before switching; the new seed loaded **166,905 rules** under ID 2. Exactly one filter is
  enabled.
- Eir and ymir UDP/TCP tests blocked ads/porn plus representative `infowars.com` and `bet365.com`
  A/AAAA queries. Facebook and Google retained Fake-IP answers, Baidu real addresses, and the native
  Heimdall name its Tailnet address. Eir's external `1.1.1.1:53` queries were also filtered.
- The bounded probe retried initial embedded-Tailnet NXDOMAIN until ready. The host resolved stub
  passed both protocols without requiring another restart. Google 204/Baidu 200 and UI 200 passed;
  authenticated API and unauthorized 401 checks passed. Proxy JSON, selectors, mode and identities
  remained unchanged. No claim of full social-site functionality or news-content classification is
  made.
- Permanent retention preserved daemon PIDs, cancelled rollback and left no failed units. No reboot
  or actual gameplay test was performed. The previous porn-only generation 21 remains available:
  `/nix/store/2y2lkhb021y33i0l7h5w2plzp20jmn0g-nixos-system-heimdall-26.11.20261111.d4f25a3`.
- Records: `/private/tmp/heimdall-adguard-expanded/` and `/run/heimdall-adguard-expanded-deploy/`.

## Initial deployment record — generation 21

- Default regressions, credential/seed helper tests, Nix assertions, the remote toplevel build and
  real nftables syntax check passed. SOPS decryption was tested privately using the host's
  SSH-derived age identity. No plaintext credential/hash was put into the store, argv or agent
  output.
- An isolated loopback-only AGH instance validated authentication, the pinned seed and real UDP/TCP
  responses before changing production. This caught that AGH 0.107.79 needs `cache_enabled=false`,
  not merely `cache_size=0`; declarations/tests were corrected and rebuilt. The staging instance and
  its private runtime files were removed before deployment.
- Scheduled `fast-nix-gc` collected the first unrooted candidate before activation. It was rebuilt
  and protected with `/run/heimdall-adguard-candidate`; retain a GC root for future prepared
  candidates.
- A ten-minute independent rollback to generation 20 was armed before activation. The first
  immediate Tailnet DNS probe hit NXDOMAIN while the embedded endpoint was becoming ready; it passed
  on retry without changing policy or re-enrolling. Separately, the resolved UDP stub needed the
  explicit restart described above. Both host stub protocols then passed. These are readiness/reload
  findings, not complete cold-boot acceptance or an upstream root-cause diagnosis.
- From eir and ymir, UDP/TCP queries to `.2` blocked `doubleclick.net` and `pornhub.com` for A and
  AAAA; Google retained Fake-IP, Baidu real-IP and the Heimdall FQDN Tailnet answers. Eir queries
  addressed to external `1.1.1.1:53` gave the same filtered results and incremented the owned NAT
  counter.
- Host and eir HTTPS returned Google 204/Baidu 200. Both Tailnet panels returned 200;
  unauthenticated AdGuard and sing-box control APIs returned 401. Authenticated AdGuard API access
  also passed through Tailnet HTTPS 8443. Port 3000 listens only on loopback; 8443 listens only on
  native Tailnet addresses.
- The loaded list has **157,986 rules**. A manual subscription refresh succeeded (`updated=0`, list
  unchanged), with protection still enabled. This verifies the update path, not a full day of
  timers.
- Private before/after checks found identical proxy JSON, all manual selector choices and Clash
  mode, unchanged native/embedded identities and native tailscaled PID. Native PeerAPI ExitDNS
  returned non-Fake-IP public Google/Baidu answers; this is not foreign-site or cellular-exit
  acceptance.
- Permanent retention did not restart sing-box, AdGuard or tailscaled again. The rollback timer was
  cancelled, and no failed system units remained. No reboot, failure-injection, actual gameplay or
  comprehensive filter false-positive acceptance was performed.

Generation 20 is the full-LAN, unfiltered-DNS rollback baseline:
`/nix/store/wjhgy3r5xslxh9jska41gf8vlfvdf0i8-nixos-system-heimdall-26.11.20261111.d4f25a3`. Do not
confuse it with generation 19's two-client admission.

Records: `/private/tmp/heimdall-adguard/` on eir; `/run/heimdall-adguard-deploy/` and
`/var/tmp/heimdall-adguard-{activate,retain}.log` on Heimdall. The initial activation wrapper's
failed state was cleared only after the readiness/stub issues were explicitly diagnosed and checks
passed. Private before/after snapshots and the temporary candidate GC root were removed after
retention; the system profile now protects the closure. The operator's trusted `ssh heimdall` alias
was also checked for password retrieval; the password itself was never displayed by the agent.
