# 1percent (`1p`)

Developed by AI, verified by [jakelo.ai](https://jakelo.ai/)

https://github.com/jakeloai/1percent

1p is a thin wrapper around ProjectDiscovery's tools (httpx, katana, nuclei).
It is not a targeted pentesting framework. It bulk-scans a list of in-scope targets
and surfaces the ~1% that are actually exploitable. Verify the finding by hand, then
submit to a VDP or BBP to build reputation fast.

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
1p targets.txt                          # plain run
1p targets.txt -H 'Cookie: cf_clearance=xxx' -H 'User-Agent: Mozilla/5.0'
1p -h                                   # help
```

`targets.txt`: one host per line - root domains or full subdomains. Anything else
(`https://`, paths, ports, comments) gets normalized.

## What it does

```javascript
targets.txt      <- pre-enumerated hosts, one per line (you bring these)
  -> httpx        live hosts + tech stack
  -> katana       crawl (JS, known-files, forms)
  -> awk filter   strip out-of-scope URLs + junk (single pass, ~0.2s/50k urls)
  -> nuclei 2a   full template sweep on live hosts
  -> nuclei 2b   recent-year CVE templates on crawled paths
  -> nuclei 2c   DAST (sqli/xss/lfi) on parameterized URLs
  -> out/hunt_<ts>/all_findings.jsonl
```

Output per run: `out/hunt_<timestamp>/`

- `all_findings.jsonl` - merged findings, feed it to your triage filter
- `httpx_full.txt` - live hosts with tech stack (pick your deep-dive targets)
- `katana_urls.txt` - in-scope endpoints
- `outof_scope.txt` - dropped URLs (check for false drops)

## Rules of engagement

- Respect every target's program policy. Mass scanning is for detection, not exploitation.
- Triage before you submit. 100 findings, 1 real bug - that is the deal.
