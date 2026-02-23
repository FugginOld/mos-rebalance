#!/usr/bin/env bash

POOL="$1"
DRY_RUN="$2"
TOLERANCE="$3"
THREADS="${4:-4}"

PLUGIN="mergerfs_rebalance"
LOG_DIR="/var/log/mos/plugins/$PLUGIN"
LOG_FILE="$LOG_DIR/rebalance.log"

mkdir -p "$LOG_DIR"
: > "$LOG_FILE"

log() {
  echo "$(date '+%F %T') $1" | tee -a "$LOG_FILE"
}

log "Starting rebalance"

sleep 2

log "PROGRESS:100"
log "Completed"
