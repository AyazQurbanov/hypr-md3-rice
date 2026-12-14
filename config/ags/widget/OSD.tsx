import { App, Astal, Gdk, Gtk } from "astal/gtk3";
import { bind } from "astal";
import { osdState } from "../lib/state";

export default function OSD(gdkmonitor: Gdk.Monitor) {
  const { BOTTOM } = Astal.WindowAnchor;

  return (
    <window
      name="ags-osd"
      className="OSD"
      gdkmonitor={gdkmonitor}
      anchor={BOTTOM}
      marginBottom={48}
      layer={Astal.Layer.OVERLAY}
      exclusivity={Astal.Exclusivity.IGNORE}
      keymode={Astal.Keymode.NONE}
      visible={bind(osdState).as((s) => s.visible)}
      application={App}
    >
      <box className="osd-pill" spacing={12} valign={Gtk.Align.CENTER}>
        <label
          className={bind(osdState).as((s) =>
            s.muted ? "ms-icon osd-icon muted" : "ms-icon osd-icon accent"
          )}
          label={bind(osdState).as((s) => s.icon)}
        />
        <levelbar
          className="md3-levelbar osd-bar"
          valign={Gtk.Align.CENTER}
          value={bind(osdState).as((s) => s.value)}
        />
        <label className="osd-label mono" label={bind(osdState).as((s) => s.label)} />
      </box>
    </window>
  );
}
