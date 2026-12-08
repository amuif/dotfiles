pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Self-contained fullscreen screen recorder (video + desktop audio) used by the bar button.
// Owns its gpu-screen-recorder process; stop = SIGINT, which makes it finalise the file.
// IPC: qs -c caelestia ipc call screenRecorder toggle|start|stop
Singleton {
    id: root

    readonly property bool recording: proc.running
    property string outFile
    property real startedAt: 0
    property int elapsed: 0

    function start(): void {
        if (recording)
            return;

        const dir = Quickshell.env("HOME") + "/Videos/Recordings";
        outFile = `${dir}/recording_${Qt.formatDateTime(new Date(), "yyyyMMdd_HH-mm-ss")}.mp4`;
        const mon = Hypr.focusedMonitor?.name ?? "screen";
        const fps = Math.round(Hypr.focusedMonitor?.lastIpcObject?.refreshRate ?? 60) || 60;

        // Output to /dev/null: gpu-screen-recorder dies of SIGPIPE if it writes to pipes Quickshell has closed
        proc.command = ["sh", "-c", 'mkdir -p "$1" && exec gpu-screen-recorder -w "$2" -f "$3" -a default_output -o "$4" >/dev/null 2>&1', "sh", dir, mon, String(fps), outFile];
        startedAt = Date.now();
        elapsed = 0;
        proc.running = true;
        console.info("ScreenRecorder: started", proc.command.join(" "));
        Quickshell.execDetached(["notify-send", "-a", "Screen recorder", "-i", "media-record", "Recording", "Screen recording started"]);
    }

    function stop(): void {
        if (!recording)
            return;
        // Ignore an accidental double-click right after starting
        if (Date.now() - startedAt < 1000)
            return;
        console.info("ScreenRecorder: stopping");
        proc.signal(2);
    }

    function toggle(): void {
        recording ? stop() : start();
    }

    Process {
        id: proc

        onExited: (code, status) => { // qmllint disable signal-handler-parameters
            const secs = (Date.now() - root.startedAt) / 1000;
            console.info("ScreenRecorder: exited", code, "after", secs.toFixed(1), "s");
            if (code === 0 || secs > 2)
                Quickshell.execDetached(["notify-send", "-a", "Screen recorder", "-i", "media-record", "Recording saved", root.outFile]);
            else
                Quickshell.execDetached(["notify-send", "-a", "Screen recorder", "-u", "critical", "Recording failed", `gpu-screen-recorder exited with code ${code}`]);
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsed = Math.floor((Date.now() - root.startedAt) / 1000)
    }

    IpcHandler {
        target: "screenRecorder"

        function toggle(): void {
            root.toggle();
        }
        function start(): void {
            root.start();
        }
        function stop(): void {
            root.stop();
        }
        function isRecording(): bool {
            return root.recording;
        }
    }
}
