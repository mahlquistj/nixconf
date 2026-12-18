pragma Singleton
// Central hardware stats source for the bar modules.
//
// Design: ONE long-lived shell process samples everything once a second
// and prints a compact JSON line; quickshell just parses lines. Steady
// state cost per tick is a handful of procfs/sysfs *reads* (bash builtins,
// no forks) — the only external command is `df`, and that runs every 30
// ticks because disk sizes never move at 1 Hz.
//
// Why not FileView: quickshell 0.3.2's FileView has no polling property
// and inotify does not fire for procfs/sysfs, so it cannot re-read
// changing kernel counters at all. Why not N short Processes per tick:
// that's N execves per second for the process lifetime; one persistent
// `sh -c 'while :; ... done'` with SplitParser is strictly cheaper and
// gives the same data. CPU usage needs two samples to diff /proc/stat,
// which the loop keeps internally — the QML side never does that math.
//
// Usage from any widget: import qs.resources, then bind on
// Stats.cpuPct, Stats.memPct, Stats.cpuTemp, Stats.gpuPct, ...
//
// Root type is Quickshell `Singleton`, not QtObject: QtObject has no
// default property, so the Process/Timer children below would fail to
// load with "Cannot assign to non-existent default property". Colors
// uses the same Singleton + FileView pattern for the same reason.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: stats

    // ==== latest sample ====
    property int cpuPct: 0
    property real memTotalGb: 0
    property real memUsedGb: 0
    readonly property real memPct: memTotalGb > 0 ? memUsedGb / memTotalGb : 0

    // -1 while no amdgpu-style sysfs node existed at the last tick
    property int gpuPct: -1
    property real vramUsedGb: 0
    property real vramTotalGb: 0

    // [{ t: mount, s: total bytes, u: used bytes, p: percent used }]
    property var disks: []
    // [{ n: chip name, l: label, v: millidegrees }] — every hwmon sensor
    property var temps: []
    property string lastSeen: ""

    // ==== convenience views (reactive: they re-run when `temps` changes) ====
    function temp(name, label) {
        for (let i = 0; i < temps.length; i++)
            if (temps[i].n === name && (label === undefined || temps[i].l === label))
                return temps[i].v / 1000;
        return -1;
    }

    readonly property real cpuTemp: temp("k10temp", "Tctl")
    readonly property real gpuTemp: temp("amdgpu", "junction")
    readonly property real nvmeTemp: temp("nvme", undefined)
    readonly property bool hasGpu: gpuPct >= 0

    // ==== the poller ====
    readonly property var pollerLines: [
        "Q='\"'",
        "i=0; cpu=0; prevT=; gp=-1; vu=0; vt=0; dj=",
        "while :; do",
        "  read -r _ u n s sl io q sq st _ < /proc/stat",
        "  tot=$((u+n+s+sl+io+q+sq+st)); id=$((sl+io))",
        "  if [ -n \"$prevT\" ]; then",
        "    dt=$((tot-prevT)); di=$((id-prevI))",
        "    if [ \"$dt\" -gt 0 ]; then cpu=$(( (100*(dt-di)+dt/2)/dt )); fi",
        "  fi",
        "  prevT=$tot; prevI=$id",
        "  mt=0; av=0",
        "  while read k v _; do",
        "    case $k in MemTotal:) mt=$v;; MemAvailable:) av=$v;; esac",
        "  done < /proc/meminfo",
        "  for d in /sys/class/drm/card*/device; do",
        "    [ -f \"$d/gpu_busy_percent\" ] || continue",
        "    gp=$(< \"$d/gpu_busy_percent\")",
        "    if [ -f \"$d/mem_info_vram_used\" ]; then vu=$(< \"$d/mem_info_vram_used\"); vt=$(< \"$d/mem_info_vram_total\"); fi",
        "  done",
        "  tp=",
        "  for h in /sys/class/hwmon/hwmon*; do",
        "    [ -f \"$h/name\" ] || continue",
        "    nm=$(< \"$h/name\")",
        "    for t in \"$h\"/temp*_input; do",
        "      [ -f \"$t\" ] || continue",
        "      v=$(< \"$t\"); b=${t##*/}; lb=${b%_input}",
        "      lf=${t%_input}_label",
        "      if [ -f \"$lf\" ]; then lb=$(< \"$lf\"); fi",
        "      tp=\"$tp{${Q}n${Q}:$Q$nm$Q,${Q}l${Q}:$Q$lb$Q,${Q}v${Q}:$v},\"",
        "    done",
        "  done",
        "  if [ $((i % 30)) -eq 0 ] || [ -z \"$dj\" ]; then",
        "    dj=",
        "    while read src sz us av2 pct tgt; do",
        "      if [ \"$sz\" -gt 0 ] 2>/dev/null; then p=$((100*us/sz)); else p=0; fi",
        "      dj=\"$dj{${Q}t${Q}:$Q$tgt$Q,${Q}s${Q}:$sz,${Q}u${Q}:$us,${Q}p${Q}:$p},\"",
        "    done <<EOF",
        "$(df -B1 -P / 2>/dev/null | tail -n +2)",
        "EOF",
        "  fi",
        "  printf '{\"cpu\":%d,\"mt\":%d,\"mu\":%d,\"gpu\":%d,\"vu\":%d,\"vt\":%d,\"disk\":[%s],\"temps\":[%s]}\\n' \"$cpu\" \"$mt\" \"$((mt-av))\" \"$gp\" \"$vu\" \"$vt\" \"${dj%,}\" \"${tp%,}\"",
        "  i=$((i+1))",
        "  sleep 1",
        "done"
    ]

    property int crashes: 0

    Process {
        id: pollerProcess
        command: ["sh", "-c", stats.pollerLines.join("\n")]
        running: true

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (!line.startsWith("{"))
                    return;
                try {
                    const d = JSON.parse(line);
                    console.log("[stats] tick:", d.cpu, Math.round(d.mt / 1048576), d.disk.length, d.temps.length);                    stats.cpuPct = d.cpu;
                    stats.memTotalGb = d.mt / 1048576;   // kB -> GiB
                    stats.memUsedGb = d.mu / 1048576;
                    stats.gpuPct = d.gpu;
                    stats.vramUsedGb = d.vu / 1073741824; // B -> GiB
                    stats.vramTotalGb = d.vt / 1073741824;
                    stats.disks = d.disk;
                    stats.temps = d.temps;
                    stats.lastSeen = Qt.formatTime(new Date(), "hh:mm:ss");
                    stats.crashes = 0;
                } catch (e) {
                    console.warn("[stats] bad line:", e);
                }
            }
        }

        // Restart if the loop dies (never should, but a battery of edge
        // cases: OOM killer, killed-by-hand during testing). Bail out
        // after a few *immediate* deaths so a broken script can't become
        // a fork bomb. NOTE: Timer cannot live inside Process (QObject,
        // no default property) — hence the sibling below.
        onRunningChanged: if (!running && stats.crashes < 5) {
            stats.crashes++;
            restartTimer.restart();
        }
    }

    Timer {
        id: restartTimer
        interval: 2000
        onTriggered: pollerProcess.running = true
    }
}
