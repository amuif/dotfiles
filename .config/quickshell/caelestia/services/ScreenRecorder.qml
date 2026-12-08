pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Self-contained fullscreen screen recorder used by the bar button (desktop audio optional).
// Owns its gpu-screen-recorder process; stop = SIGINT, which makes it finalise the file.
// IPC: qs -c caelestia ipc call screenRecorder toggle|start|stop|setAudio <true|false>
Singleton {
    id: root

    readonly property bool recording: proc.running
    property string outFile
    property real startedAt: 0
    property int elapsed: 0
    // Persisted choice from the bar dropdown
    property alias withAudio: settings.withAudio

    function setAudio(on: bool): void {
        settings.withAudio = on;
    }

    function start(): void {
        if (recording)
            return;

        const dir = Quickshell.env("HOME") + "/Videos/Recordings";
        outFile = `${dir}/recording_${Qt.formatDateTime(new Date(), "yyyyMMdd_HH-mm-ss")}.mp4`;
        const mon = Hypr.focusedMonitor?.name ?? "screen";
        const fps = Math.round(Hypr.focusedMonitor?.lastIpcObject?.refreshRate ?? 60) || 60;

        // Output to /dev/null: gpu-screen-recorder dies of SIGPIPE if it writes to pipes Quickshell has closed
        const audio = withAudio ? "-a default_output" : "";
        proc.command = ["sh", "-c", `mkdir -p "$1" && exec gpu-screen-recorder -w "$2" -f "$3" ${audio} -o "$4" >/dev/null 2>&1`, "sh", dir, mon, String(fps), outFile];
        startedAt = Date.now();
        elapsed = 0;
        proc.running = true;
        console.info("ScreenRecorder: started", proc.command.join(" "));
        Quickshell.execDetached(["notify-send", "-a", "Screen recorder", "-i", "media-record", "Recording", withAudio ? "Screen recording started (with audio)" : "Screen recording started (no audio)"]);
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

    FileView {
        path: `${Quickshell.env("HOME")}/.local/state/caelestia/screenrecorder.json`
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { // qmllint disable signal-handler-parameters
            if (err === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: settings

            property bool withAudio: true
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
        function setAudio(on: bool): void {
            root.setAudio(on);
        }
        function isRecording(): bool {
            return root.recording;
        }
    }
}
