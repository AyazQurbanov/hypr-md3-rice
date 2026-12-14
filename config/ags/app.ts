import { App } from "astal/gtk3";
import { exec } from "astal";
import Wp from "gi://AstalWp";
import { CONFIG_DIR, THEMES, getBrightnessPercent } from "./lib/utils";
import {
  activeTheme,
  backlightAvailable,
  brightnessLevel,
  toggleDashboard,
  toggleQuickSettings,
  showOsd,
} from "./lib/state";
import Bar from "./widget/Bar";
import Dashboard from "./widget/Dashboard";
import QuickSettings from "./widget/QuickSettings";
import OSD from "./widget/OSD";
import NotificationPopups from "./widget/Notifications";

const SCSS_ENTRY = `${CONFIG_DIR}/ags/style/main.scss`;
const CSS_OUT = `${CONFIG_DIR}/ags/style/compiled.css`;

function compileAndApplyCss(): void {
  try {
    exec(["sass", SCSS_ENTRY, CSS_OUT, "--no-source-map"]);
    App.apply_css(CSS_OUT, true);
  } catch (err) {
    console.error("[ags] Failed to compile/apply SCSS:", err);
  }
}

function triggerVolumeOsd(): void {
  const speaker = Wp.get_default()?.audio.defaultSpeaker;
  if (!speaker) return;
  const muted = speaker.mute;
  const vol = speaker.volume;
  const icon = muted
    ? "volume_off"
    : vol > 0.6
      ? "volume_up"
      : vol > 0.05
        ? "volume_down"
        : "volume_mute";
  showOsd({
    icon,
    label: muted ? "Muted" : `${Math.round(vol * 100)}%`,
    value: muted ? 0 : Math.min(vol, 1),
    muted,
  });
}

function triggerBrightnessOsd(): void {
  if (!backlightAvailable) return;
  const pct = getBrightnessPercent();
  brightnessLevel.set(pct);
  showOsd({
    icon: pct > 65 ? "brightness_high" : pct > 30 ? "brightness_medium" : "brightness_low",
    label: `${pct}%`,
    value: pct / 100,
  });
}

App.start({
  instanceName: "hypr-md3",
  css: (() => {
    try {
      exec(["sass", SCSS_ENTRY, CSS_OUT, "--no-source-map"]);
    } catch {
      // Fallback to pre-compiled CSS if sass is unavailable at boot
    }
    return CSS_OUT;
  })(),
  main() {
    const monitors = App.get_monitors();
    monitors.forEach((gdkmonitor) => {
      Bar(gdkmonitor);
      NotificationPopups(gdkmonitor);
    });
    const primaryMonitor = monitors[0];
    if (primaryMonitor) {
      Dashboard(primaryMonitor);
      QuickSettings(primaryMonitor);
      OSD(primaryMonitor);
    }
  },
  requestHandler(request: string, res: (response: unknown) => void) {
    if (request === "reload-css") {
      compileAndApplyCss();
      res("css reloaded");
      return;
    }
    if (request.startsWith("theme-changed:")) {
      const nextTheme = request.split(":")[1] || "graphite";
      if (!THEMES.some((t) => t.id === nextTheme)) {
        res("invalid theme");
        return;
      }
      activeTheme.set(nextTheme);
      compileAndApplyCss();
      res(`theme updated to ${nextTheme}`);
      return;
    }
    if (request === "toggle:dashboard") {
      toggleDashboard();
      res("dashboard toggled");
      return;
    }
    if (request === "toggle:quicksettings") {
      toggleQuickSettings();
      res("quicksettings toggled");
      return;
    }
    if (request === "osd:volume") {
      triggerVolumeOsd();
      res("osd volume");
      return;
    }
    if (request === "osd:brightness") {
      triggerBrightnessOsd();
      res("osd brightness");
      return;
    }
    res(`unknown request: ${request}`);
  },
});
