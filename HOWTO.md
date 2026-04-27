# How to Run the MergerFS Rebalance Script

This document explains how to install and run `mergerfs-rebalance.sh` — the core script that redistributes files across a [mergerfs](https://github.com/trapexit/mergerfs) pool to even out disk usage.

---

## Prerequisites

| Requirement | Notes |
|---|---|
| **Bash 4+** | Required for associative arrays (`declare -A`) |
| **mergerfs** | The pool must already be mounted as a `fuse.mergerfs` filesystem |
| **rsync** | Used to safely move files across branch filesystems |
| **df** | Standard coreutils; must support `--output=avail` (GNU coreutils) |
| **snapraid** *(optional)* | If installed, `snapraid sync` is run automatically after a live rebalance |

---

## Installation

### Option A — Via the plugin installer (recommended for MOS)

> **Warning:** `setup.sh` is a scaffolding/regeneration script — it overwrites tracked files including `functions`, `settings.json`, `README.md`, and `bin/mergerfs-rebalance.sh` using `cat > …`. Do **not** run it if you have local edits to those files. It does **not** install anything to `/usr/bin/plugins`; that is done by the `install` function in the next step.

If you still want to regenerate all plugin files from scratch, run from the repository root:

```bash
bash setup.sh
```

Then install the plugin through the `functions` helper (requires root):

```bash
source ./functions
sudo bash -c "$(declare -f install); install"
```

This copies `bin/mergerfs-rebalance.sh` to `/usr/bin/plugins/mergerfs-rebalance.sh` and makes it executable.

### Option B — Manual

Copy the script to any location on your `$PATH` and mark it executable (requires root for system-wide paths):

```bash
sudo cp bin/mergerfs-rebalance.sh /usr/local/bin/mergerfs-rebalance.sh
sudo chmod +x /usr/local/bin/mergerfs-rebalance.sh
```

---

## Usage

```
mergerfs-rebalance.sh [POOL] [DRY_RUN] [TOLERANCE]
```

| Argument | Default | Description |
|---|---|---|
| `POOL` | `/mnt/mosarray` | Mount point of the mergerfs pool to rebalance |
| `DRY_RUN` | `true` | `true` = preview only (no files moved); `false` = live run |
| `TOLERANCE` | `5` | Percentage threshold below the average free-space before a branch is considered overfull |

> **Always do a dry run first** to verify what would be moved before running a live rebalance.

### Examples

**Dry run against the default pool** (safe — no files are moved):
```bash
/usr/bin/plugins/mergerfs-rebalance.sh
```

**Dry run against a custom pool path:**
```bash
/usr/bin/plugins/mergerfs-rebalance.sh /mnt/mypool
```

**Live rebalance with default tolerance (5%):**
```bash
/usr/bin/plugins/mergerfs-rebalance.sh /mnt/mosarray false
```

**Live rebalance with a tighter tolerance (2%):**
```bash
/usr/bin/plugins/mergerfs-rebalance.sh /mnt/mosarray false 2
```

---

## Configuration (`settings.json`)

The default values used by the MOS UI are stored in `settings.json` at the repository root:

```json
{
  "dry_run": true,
  "threads": 4,
  "tolerance": 5,
  "pool": "/mnt/mosarray"
}
```

Edit this file before installing to change the defaults surfaced in the MOS plugin interface. Note that `threads` is reserved for future use and is not currently passed to the script.

---

## Running via the MOS Plugin Interface

After the plugin is installed, you can trigger a rebalance directly from the MOS web UI:

1. Open the MOS dashboard.
2. Navigate to **Plugins → MergerFS Rebalance**.
3. Click **Run Rebalance**.
4. Live log output will appear on the page and refresh every 2 seconds.

You can also call plugin functions programmatically through the MOS API:

```bash
# Trigger a rebalance
curl -X POST http://<mos-host>:<port>/mos/plugins/executefunction \
  -H 'Content-Type: application/json' \
  -d '{"plugin":"mergerfs_rebalance","function":"rebalance"}'

# Fetch the last 200 log lines
curl -X POST http://<mos-host>:<port>/mos/plugins/executefunction \
  -H 'Content-Type: application/json' \
  -d '{"plugin":"mergerfs_rebalance","function":"logs"}'

# Get the latest progress marker
curl -X POST http://<mos-host>:<port>/mos/plugins/executefunction \
  -H 'Content-Type: application/json' \
  -d '{"plugin":"mergerfs_rebalance","function":"status"}'
```

---

## Logs

All output is written to:

```
/var/log/mos/plugins/mergerfs_rebalance/rebalance.log
```

The log is **truncated at the start of each run**. If you need to preserve history, copy or rotate the log before running.

Progress markers (`PROGRESS:90`, `PROGRESS:100`) are embedded in the log and are used by the MOS UI to track completion.

---

## How It Works (brief overview)

1. **Detects branches** — reads `/proc/mounts` to find the colon-separated branch paths for the mergerfs mount.
2. **Cross-checks snapraid** — if `/etc/snapraid.conf` exists, warns about any branch not listed as a snapraid data drive.
3. **Measures free space** — calls `df --output=avail` on every branch and computes the average.
4. **Moves files** — for any branch whose free space is more than `TOLERANCE`% below the average, files are moved (via `rsync -a --remove-source-files`) to the branch with the most free space until the branch is back within tolerance.
5. **Runs snapraid sync** — if `snapraid` is on the path and `DRY_RUN=false` and no move errors occurred, `snapraid sync` is executed automatically.

---

## Troubleshooting

| Error | Likely Cause | Fix |
|---|---|---|
| `No mergerfs mount found for pool: …` | The pool path is not a `fuse.mergerfs` mount | Check `cat /proc/mounts` and verify the mount point |
| `No branches with readable free space found` | A branch path is unmounted or the disk is failing | Run `df <branch>` manually and check disk health |
| `ERROR: failed to move … -> …` *(substring match)* | rsync failure (permissions, no space, I/O error) | Check disk health and rsync error output in the log |
| `snapraid sync failed` | snapraid configuration or disk error | Run `snapraid status` / `snapraid check` and review snapraid logs |
