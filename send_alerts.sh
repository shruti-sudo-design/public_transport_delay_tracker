#!/usr/bin/env bash
# ============================
# Transport Alert System
# Sends email alerts for heavy delays
# Fully WSL + Gmail App Password compatible
# ============================

# --- FIX WSL / CRON ENVIRONMENT ---
export HOME="/home/jitin"
export MAILRC="/home/jitin/.mailrc"

# --- PATHS ---
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTDIR="${PROJECT_DIR}/output"
DATE=$(date +%F)
INCSV="${OUTDIR}/daily_${DATE}.csv"

# --- THRESHOLD (in minutes) ---
THRESHOLD=30

# --- EMAIL RECIPIENT ---
TO="sriramkalluri26@gmail.com"

# --- LOGGING ---
LOGFILE="${PROJECT_DIR}/logs/alerts_${DATE}.log"

echo "[$(date)] Running send_alerts.sh" >> "$LOGFILE"

# --- CHECK INPUT FILE ---
if [ ! -f "$INCSV" ]; then
    echo "[$(date)] ERROR: Daily CSV not found: $INCSV" >> "$LOGFILE"
    echo "No daily CSV found. Run tracker.sh first."
    exit 1
fi

# --- FILTER HEAVY DELAYS ---
HEAVYFILE="${OUTDIR}/heavy_${DATE}.csv"

awk -F, -v th="$THRESHOLD" '
    NR==1 { print; next }
    $7 > th { print }
' "$INCSV" > "$HEAVYFILE"

# --- CHECK IF ANY HEAVY DELAYS FOUND ---
if [ $(wc -l < "$HEAVYFILE") -le 1 ]; then
    echo "[$(date)] No heavy delays found." >> "$LOGFILE"
    echo "No heavy delays."
    exit 0
fi

# --- SEND EMAIL ---
SUBJECT="ALERT: Heavy delays detected on $DATE"

# Use absolute path to mailx to avoid WSL confusion
/usr/bin/mailx -s "$SUBJECT" "$TO" < "$HEAVYFILE"

if [ $? -eq 0 ]; then
    echo "[$(date)] ALERT SENT to $TO" >> "$LOGFILE"
    echo "Alert sent!"
else
    echo "[$(date)] EMAIL FAILED" >> "$LOGFILE"
    echo "Mail sending FAILED. Check SMTP configuration."
fi

