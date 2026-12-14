import { App, Astal, Gdk, Gtk } from "astal/gtk3";
import { Variable, bind, execAsync } from "astal";
import Hyprland from "gi://AstalHyprland";
import Mpris from "gi://AstalMpris";
import Tray from "gi://AstalTray";
import Wp from "gi://AstalWp";
import Network from "gi://AstalNetwork";
import Battery from "gi://AstalBattery";
import Notifd from "gi://AstalNotifd";
import {
  dashboardVisible,
  quickSettingsVisible,
  toggleDashboard,
  toggleQuickSettings,
} from "../lib/state";
import { mapKeyboardLayout } from "../lib/utils";

const clockLabel = Variable("").poll(1000, () => {
  const now = new Date();
  const hh = String(now.getHours()).padStart(2, "0");
  const mm = String(now.getMinutes()).padStart(2, "0");
  const day = now.toLocaleDateString("en-US", { weekday: "short", day: "numeric", month: "short" });
  return `${day}  ·  ${hh}:${mm}`;
});

function Workspaces() {
  const hypr = Hyprland.get_default();
  const ids = [1, 2, 3, 4, 5, 6, 7];

  return (
    <box className="bar-pill workspaces" spacing={6}>
      {ids.map((id) => {
        const stateClass = Variable.derive(
          [bind(hypr, "focusedWorkspace"), bind(hypr, "workspaces")],
          (focused, list) => {
            if (focused?.id === id) return "ws-pill active";
            const exists = list.some((ws) => ws.id === id && ws.clients.length > 0);
            return exists ? "ws-pill occupied" : "ws-pill empty";
          }
        );

        return (
          <button
            className={bind(stateClass)}
            tooltipText={`Workspace ${id}`}
            onClicked={() => hypr.dispatch("workspace", String(id))}
            onDestroy={() => stateClass.drop()}
          >
            <label label={String(id)} className="ws-num" />
          </button>
        );
      })}
    </box>
  );
}

function ActiveWindowTitle() {
  const hypr = Hyprland.get_default();
  const focused = bind(hypr, "focusedClient");

  return (
    <box className="bar-pill active-window" visible={focused.as(Boolean)}>
      {focused.as((client) => {
        if (!client) return <box />;
        const title = bind(client, "title").as((t) => {
          const clean = (t || client.class || "Desktop").trim();
          return clean.length > 36 ? `${clean.slice(0, 35)}…` : clean;
        });
        return (
          <box spacing={6}>
            <label className="ms-icon small accent" label="web_asset" />
            <label className="window-title" label={title} />
          </box>
        );
      })}
    </box>
  );
}

function MiniPlayer() {
  const mpris = Mpris.get_default();

  return (
    <box visible={bind(mpris, "players").as((ps) => ps.length > 0)}>
      {bind(mpris, "players").as((players) => {
        const player = players.find((p) => p.playbackStatus === Mpris.PlaybackStatus.PLAYING) || players[0];
        if (!player) return <box />;

        const trackLabel = Variable.derive(
          [bind(player, "artist"), bind(player, "title")],
          (artist, title) => {
            const text = artist ? `${artist} — ${title || "Unknown"}` : title || "Media";
            return text.length > 28 ? `${text.slice(0, 27)}…` : text;
          }
        );

        const playIcon = bind(player, "playbackStatus").as((s) =>
          s === Mpris.PlaybackStatus.PLAYING ? "pause" : "play_arrow"
        );

        return (
          <box className="bar-pill mini-player" spacing={6} onDestroy={() => trackLabel.drop()}>
            <button
              className="mini-play-btn"
              tooltipText="Play / Pause"
              onClicked={() => player.play_pause()}
            >
              <label className="ms-icon small" label={playIcon} />
            </button>
            <button
              className="mini-track-btn"
              tooltipText="Open Media Dashboard"
              onClicked={toggleDashboard}
            >
              <label className="mini-track-label" label={bind(trackLabel)} />
            </button>
          </box>
        );
      })}
    </box>
  );
}

function KeyboardIndicator() {
  const hypr = Hyprland.get_default();
  const layout = Variable("EN");

  // Query initial layout from hyprctl
  execAsync(["bash", "-c", "hyprctl devices -j | jq -r '.keyboards[] | select(.main == true) | .active_keymap' | head -n1"])
    .then((out) => {
      if (out.trim()) layout.set(mapKeyboardLayout(out.trim()));
    })
    .catch(() => {});

  hypr.connect("keyboard-layout", (_self, _kbName, layoutName) => {
    layout.set(mapKeyboardLayout(layoutName));
  });

  return (
    <button
      className="bar-pill kb-pill"
      tooltipText="Switch keyboard layout"
      onClicked={() => execAsync(["hyprctl", "switchxkblayout", "all", "next"]).catch(() => {})}
      onDestroy={() => layout.drop()}
    >
      <box spacing={4}>
        <label className="ms-icon small muted" label="keyboard" />
        <label className="kb-label mono" label={bind(layout)} />
      </box>
    </button>
  );
}

function SysTray() {
  const tray = Tray.get_default();

  return (
    <box className="bar-pill systray" spacing={4} visible={bind(tray, "items").as((i) => i.length > 0)}>
      {bind(tray, "items").as((items) =>
        items.map((item) => (
          <menubutton
            className="tray-item"
            tooltipMarkup={bind(item, "tooltipMarkup")}
            usePopover={false}
            actionGroup={bind(item, "actionGroup").as((ag) => ["dbusmenu", ag])}
            menuModel={bind(item, "menuModel")}
          >
            <icon gicon={bind(item, "gicon")} />
          </menubutton>
        ))
      )}
    </box>
  );
}

function QuickSettingsTrigger() {
  const wp = Wp.get_default();
  const speaker = wp?.audio.defaultSpeaker;
  const network = Network.get_default();
  const battery = Battery.get_default();
  const notifd = Notifd.get_default();

  const volIcon = speaker
    ? Variable.derive([bind(speaker, "mute"), bind(speaker, "volume")], (m, v) =>
        m ? "volume_off" : v > 0.6 ? "volume_up" : v > 0.05 ? "volume_down" : "volume_mute"
      )
    : Variable("volume_up");

  const netIcon = bind(network, "primary").as((p) =>
    p === Network.Primary.WIFI
      ? "wifi"
      : p === Network.Primary.WIRED
        ? "lan"
        : "wifi_off"
  );

  return (
    <button
      className={bind(quickSettingsVisible).as((open) =>
        open ? "bar-pill qs-trigger active" : "bar-pill qs-trigger"
      )}
      tooltipText="Quick Settings (Super + N)"
      onClicked={toggleQuickSettings}
      onDestroy={() => volIcon.drop()}
    >
      <box spacing={8}>
        <label className="ms-icon small" label={netIcon} />
        <label className="ms-icon small" label={bind(volIcon)} />
        <box
          spacing={3}
          visible={bind(battery, "isPresent")}
        >
          <label
            className="ms-icon small"
            label={bind(battery, "charging").as((c) => (c ? "battery_charging_full" : "battery_std"))}
          />
          <label
            className="mono small-text"
            label={bind(battery, "percentage").as((p) => `${Math.round(p * 100)}%`)}
          />
        </box>
        <label
          className="ms-icon small accent"
          visible={bind(notifd, "notifications").as((n) => n.length > 0)}
          label={bind(notifd, "dontDisturb").as((d) => (d ? "notifications_off" : "notifications_active"))}
        />
      </box>
    </button>
  );
}

export default function Bar(gdkmonitor: Gdk.Monitor) {
  const { TOP, LEFT, RIGHT } = Astal.WindowAnchor;

  return (
    <window
      name="ags-bar"
      className="Bar"
      gdkmonitor={gdkmonitor}
      exclusivity={Astal.Exclusivity.EXCLUSIVE}
      anchor={TOP | LEFT | RIGHT}
      application={App}
      marginTop={8}
      marginLeft={12}
      marginRight={12}
    >
      <centerbox className="bar-container">
        {/* Left: Workspaces + Active Window */}
        <box halign={Gtk.Align.START} spacing={8}>
          <Workspaces />
          <ActiveWindowTitle />
        </box>

        {/* Center: Clock / Dashboard trigger + Compact MPRIS Mini-Player */}
        <box halign={Gtk.Align.CENTER} spacing={8}>
          <button
            className={bind(dashboardVisible).as((open) =>
              open ? "bar-pill clock-pill active" : "bar-pill clock-pill"
            )}
            tooltipText="Toggle Desktop Dashboard (Super + G)"
            onClicked={toggleDashboard}
          >
            <box spacing={6}>
              <label className="ms-icon small accent" label="widgets" />
              <label className="clock-text mono" label={bind(clockLabel)} />
            </box>
          </button>
          <MiniPlayer />
        </box>

        {/* Right: Tray + Keyboard Layout + Quick Settings */}
        <box halign={Gtk.Align.END} spacing={8}>
          <SysTray />
          <KeyboardIndicator />
          <QuickSettingsTrigger />
        </box>
      </centerbox>
    </window>
  );
}
