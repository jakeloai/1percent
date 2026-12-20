# 1percent (`1p`)

Developed by AI, verified by [jakelo.ai](https://jakelo.ai/)

https://github.com/jakeloai/1percent

1p is a thin wrapper around ProjectDiscovery's tools (httpx, katana, nuclei).
It is not a targeted pentesting framework. It bulk-scans a list of authorized,
in-scope targets and surfaces the small fraction of findings worth manual
verification. Verify each finding by hand, then submit it to a VDP or BBP.

> A hacker has to hack their own life and career first before becoming a real hacker.

## Install

```bash
git clone https://github.com/jakeloai/1percent.git && cd 1percent
./install.sh
```

Installs the PD binaries into `~/.local/bin` (override with `--dir /path`) and
links `1p` into your PATH.

Note on httpx: pip's `httpx` is a Python library, not a CLI, so it never conflicts.
If a different non-PD `httpx` binary already exists in your PATH, the installer
names the ProjectDiscovery one `httpx-pd` and `1p` picks it up automatically.

## Usage

```bash
1p targets.txt                           # scan mode + exact-host scope (default)
1p targets.txt --mode recon              # probe and crawl only
1p targets.txt --mode scan --scope exact
1p targets.txt --mode dast --scope subdomains
1p targets.txt -H 'Cookie: cf_clearance=xxx' -H 'User-Agent: Mozilla/5.0'
1p targets.txt --mode scan --include-rr  # include request/response in JSONL
1p -h                                    # help
```

### Modes

| Mode | What runs |
| --- | --- |
| `recon` | httpx probing and scoped Katana crawling only |
| `scan` | Recon, general non-CVE scan, and all-year CVE scan; this is the default |
| `dast` | Everything in `scan`, plus active SQLi/XSS/LFI testing on parameterized URLs |

DAST is opt-in. Only use `--mode dast` where active testing is explicitly authorized.

### Scope

| Scope | Behavior |
| --- | --- |
| `exact` | Allow only the exact input hostnames; this is the default and safest option |
| `subdomains` | Allow the input hostnames and their subdomains |

For example, with `example.com` in `targets.txt`:

- `--scope exact` allows `example.com` but drops `api.example.com`.
- `--scope subdomains` allows both.

Scope is **host-based**, not path- or port-based. If a program only authorizes
specific paths or ports, narrow the job accordingly before scanning.

Katana receives an explicit crawl-scope allowlist before crawling starts. httpx
and Katana results are then filtered again as a second layer of protection.
Dropped URLs remain available in `outof_scope.txt` for review.

Be careful when combining authentication headers with `--scope subdomains`:
those headers may be sent to every in-scope host reached by the scan.

## Input format

`targets.txt` accepts one target per line: root domains, full subdomains, or URLs.
Blank lines, comments, surrounding whitespace, and CRLF line endings are handled.

URLs and ports are preserved for probing. A normalized hostname allowlist is
derived separately for scope enforcement.

```text
example.com
api.example.com
https://demo.example.org:8080/path
# comments and blank lines are ignored
```

Start with hosts you have already enumerated and confirmed as in scope. `1p` does
not perform subdomain enumeration for you.

## What it does

```text
targets.txt
  -> normalize input + derive host allowlist
  -> httpx                 live hosts + tech stack
  -> scope filter          drop anything outside the selected scope
  -> katana                crawl with pre-crawl scope enforcement
  -> scope filter          second-pass validation + out-of-scope audit trail
  -> all_targets.txt       in-scope live roots + crawled URLs

scan mode (default):
  -> nuclei 2a             general non-CVE templates on live roots
                           (cve, dos, intrusive tags excluded)
  -> nuclei 2b             all-year CVE templates on all_targets.txt
                           (dos, intrusive tags excluded)

dast mode only:
  -> nuclei 2c             active SQLi/XSS/LFI DAST on parameterized URLs

  -> out/hunt_<timestamp>_<pid>/all_findings.jsonl
```

A failed dependency or scan step stops the run and points to the relevant log.
A zero-finding output should therefore not be confused with a silently failed
scan.

## Output

Each run creates a unique directory: `out/hunt_<timestamp>_<pid>/`.

| File | Contents |
| --- | --- |
| `all_findings.jsonl` | Merged findings, ready for your triage filter |
| `httpx_full.txt` | Live hosts with status, title, server, and technology details |
| `live_hosts.txt` | In-scope live root URLs |
| `katana_urls.txt` | In-scope crawled endpoints |
| `all_targets.txt` | Combined live roots and crawled URLs used by the CVE scan |
| `params.txt` | Parameterized URLs used by DAST mode |
| `outof_scope.txt` | Dropped URLs; review these for false drops |
| `targets_hosts.txt` | Normalized hostname allowlist |
| `p2a_general.jsonl` | General non-CVE findings |
| `p2b_cve.jsonl` | All-year CVE findings |
| `p2c_dast.jsonl` | DAST findings, when DAST runs and parameters exist |
| `logs/` | stderr logs for individual scan steps |

`--include-rr` adds request/response data to Nuclei JSONL output for manual
replay and triage. This can make output much larger and may capture cookies,
tokens, or other sensitive data. Output directories are created with restricted
permissions; handle and share them accordingly.

## Rules of engagement

- Only scan targets you are authorized to test.
- Respect every target's program policy, scope, and rate limits.
- Start with `--mode recon`; review the derived scope before enabling scans.
- Mass scanning is for detection, not proof of exploitation.
- Triage before you submit. 100 findings, 1 real bug — that is the deal.
