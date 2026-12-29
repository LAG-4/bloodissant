#!/bin/zsh
# Times the port's readings beside Vorssaint's own Swift, in microseconds (median). With `check`, prints both sets of
# values instead. Usage: VORSSAINT=/path/to/vorssaint-utils ./bench/run.sh [check]
set -euo pipefail
cd "$(dirname "$0")/.."
v="${VORSSAINT:-../vorssaint-utils}/Sources"
s="$v/Vorssaint/Services"
./oracle/cut.sh "$s"
"${BLOOD:-blood}" build bench.main --release -o build/bench >/dev/null &
port=$!
swiftc -O -I "$v/VMStatisticsCompat" bench/vorssaint/{main,stubs}.swift "$s"/Metrics/{MetricFormat,NetworkSampler,NetworkProcessSupport,VMStatisticsDecoder,DiskSampler,DiskSupport,PowerSampler,BatteryTimeSupport,MaxCapacityProbe,TemperatureSensorSelector}.swift "$s"/{SystemInfo,BoundedProcessRunner,ScrollWheelSupport,SmoothScrollSupport,EventTimestamp}.swift "$s"/SystemMonitor/SMCClient.swift "$s"/FanControl/FanControlSupport.swift "$s"/PortManager/PortManagerSupport.swift "$s"/Metrics/USBDeviceSampler.swift "$v"/Vorssaint/Core/URLCleaning.swift build/oracle/{geometry,text}.swift -o build/bench-vorssaint
wait $port
if [[ "${1:-}" == check ]]; then
    build/bench-vorssaint > build/oracle/bench-v.txt &
    build/bench > build/oracle/bench-p.txt
    wait
    paste -d'\n' build/oracle/bench-v.txt build/oracle/bench-p.txt
else
    # One after the other, so neither slows the other down.
    build/bench-vorssaint time > build/oracle/bench-v.txt
    build/bench time > build/oracle/bench-p.txt
    printf '%-28s %12s %12s %8s\n' reading vorssaint port faster
    paste build/oracle/bench-v.txt build/oracle/bench-p.txt | awk -F'\t' '{ printf "%-28s %12.2f %12.2f %7.1fx\n", $1, $2, $4, $2 / $4 }'
fi
