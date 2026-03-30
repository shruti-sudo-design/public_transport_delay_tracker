#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTDIR="${PROJECT_DIR}/output"
DATE=$(date +%F)
INCSV="${OUTDIR}/daily_${DATE}.csv"
SUMMARY="${OUTDIR}/summary_${DATE}.csv"
PNG="${OUTDIR}/delay_chart_${DATE}.png"
HTML="${OUTDIR}/report_${DATE}.html"

if [ ! -f "$INCSV" ]; then
    echo "Run tracker.sh first."
    exit 1
fi

# Summary generation
awk -F, '
NR==1 {next}
{
    total++
    if ($7 != "MISSING") {
        sum += $7
        count++
    }
    if ($8=="YES") delayed++
}
END {
    avg=(count>0?sum/count:0)
    printf "date,total_rows,delayed_rows,avg_delay\n"
    printf "%s,%d,%d,%.2f\n", "'$DATE'", total, delayed, avg
}' "$INCSV" > "$SUMMARY"

# Prepare avg per route data for plotting
awk -F, '
NR>1 && $7!="MISSING" {
    sum[$2] += $7
    count[$2]++
}
END {
    for(r in sum)
        printf "%s %f\n", r, sum[r]/count[r]
}' "$INCSV" > "${OUTDIR}/route_avg_delay.dat"

# If empty, skip chart
if [ ! -s "${OUTDIR}/route_avg_delay.dat" ]; then
    echo "" > "$PNG"
else
gnuplot <<EOF
set terminal png size 800,400
set output "$PNG"
set title "Average Delay per Route ($DATE)"
set style fill solid
set boxwidth 0.5
set grid
plot "${OUTDIR}/route_avg_delay.dat" using 2:xtic(1) with boxes notitle
EOF
fi

# HTML report
cat <<EOF > "$HTML"
<!DOCTYPE html>
<html>
<head>
<title>Transport Report $DATE</title>
<style>
body { font-family: Arial; padding:20px; }
table, th, td { border:1px solid #ccc; border-collapse: collapse; padding:8px; }
</style>
</head>
<body>
<h1>Daily Transport Report ($DATE)</h1>

<h2>Summary</h2>
<pre>$(cat "$SUMMARY")</pre>

<h2>Average Delay Chart</h2>
<img src="$(basename "$PNG")" width="600">

<h2>Raw Data</h2>
<a href="$(basename "$INCSV")">Download CSV</a>

</body>
</html>
EOF


echo "Report generated at $HTML"
