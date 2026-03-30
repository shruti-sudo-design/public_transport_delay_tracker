#!/usr/bin/env bash
set -euo pipefail

# Directories
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
TIMETABLE="${PROJECT_DIR}/timetable.csv"
DELAYS="${PROJECT_DIR}/delays.csv"
OUTDIR="${PROJECT_DIR}/output"
LOGDIR="${PROJECT_DIR}/logs"
DATE=$(date +%F)
OUTCSV="${OUTDIR}/daily_${DATE}.csv"
LOGFILE="${LOGDIR}/tracker_${DATE}.log"
THRESHOLD_MIN=15

mkdir -p "$OUTDIR" "$LOGDIR"

echo "[$(date)] Starting tracker" >> "$LOGFILE"

# Auto fix timestamps: replace T with space
sed -i 's/T/ /g' "$TIMETABLE" "$DELAYS"

# Clean CSVs
awk 'BEGIN{FS=OFS=","} /^#/ {next} NF>0 {print}' "$TIMETABLE" > "${OUTDIR}/tt_clean.csv"
awk 'BEGIN{FS=OFS=","} /^#/ {next} NF>0 {print}' "$DELAYS" > "${OUTDIR}/del_clean.csv"

# Output header
echo "date,route_id,vehicle_id,stop_id,scheduled_arrival,actual_arrival,delay_minutes,flagged" > "$OUTCSV"

# AWK join logic
awk -v OFS=',' -v out="$OUTCSV" -v thr="$THRESHOLD_MIN" '
  BEGIN { FS=OFS="," }
  
  # Load delays into memory
  NR==FNR {
      if (NR==1) { for(i=1;i<=NF;i++) dcol[$i]=i; next }
      key = $dcol["vehicle_id"] "|" $dcol["stop_id"]
      d_actual[key] = $dcol["actual_arrival"]
      next
  }

  # Process timetable
  FNR==1 {
      for(i=1;i<=NF;i++) tcol[$i]=i
      next
  }

  {
      route=$tcol["route_id"]
      vid=$tcol["vehicle_id"]
      sid=$tcol["stop_id"]
      sched=$tcol["scheduled_arrival"]

      key = vid "|" sid
      actual = (key in d_actual ? d_actual[key] : "")

      if (actual=="") {
          delay="MISSING"
          flagged="MISSING_ACTUAL"
      } 
      else {
          # Convert timestamps
          cmd1="date -d \"" sched "\" +%s"
          cmd2="date -d \"" actual "\" +%s"
          cmd1 | getline ts1; close(cmd1)
          cmd2 | getline ts2; close(cmd2)
          
          diff = ts2 - ts1
          delay = int(diff / 60)
          flagged = (delay > thr ? "YES" : "NO")
      }

      print "'$DATE'", route, vid, sid, sched, actual, delay, flagged >> out
  }
' "${OUTDIR}/del_clean.csv" "${OUTDIR}/tt_clean.csv"

echo "Tracker complete. Output: $OUTCSV"
