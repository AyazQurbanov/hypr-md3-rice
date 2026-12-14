import { App, Astal, Gdk, Gtk } from "astal/gtk3";
import { Variable, bind, execAsync } from "astal";
import Wp from "gi://AstalWp";
import Network from "gi://AstalNetwork";
import Bluetooth from "gi://AstalBluetooth";
import Notifd from "gi://AstalNotifd";
import PowerProfiles from "gi://AstalPowerProfiles";
import {
  activeTheme,
  backlightAvailable,
  brightnessLevel,
  nightLightEnabled,
  quickSettingsVisible,
  toggleNightLight,
} from "../lib/state";
import {
  THEMES,
  setBrightnessPercent,
  switchTheme,
} from "../lib/utils";

function ThemePickerCard() {
  return (
    <box vertical className="md3-subcard theme-picker" spacing={10}>
      <box>
        <box spacing={6} hexpand>
          <label className="ms-icon small accent" label="palette" />
          <label className="subcard-title" label="Material Palette" />
        </box>
        <label
          className="chip mono"
          label={bind(activeTheme).as((id) => THEMES.find((t) => t.id === id)?.label || id)}
        />
      </box>

      <box homogeneous spacing={10} halign={Gtk.Align.FILL}>
        {THEMES.map((theme) => (
          <button
            className={bind(activeTheme).as((cur) =>
              cur === theme.id ? "swatch-btn active" : "swatch-btn"
            )}
            tooltipText={`${theme.label} — ${theme.description}`}
            onClicked={() => {
              activeTheme.set(theme.id);
              switchTheme(theme.id);
            }}
          >
            <box vertical halign={Gtk.Align.CENTER} spacing={5}>
              <box
                className="swatch-dot"
                halign={Gtk.Align.CENTER}
                valign={Gtk.Align.CENTER}
                css={`background-color: ${theme.swatch};`}
              >
                <label
                  className="ms-icon swatch-check"
                  visible={bind(activeTheme).as((cur) => cur === theme.id)}
                  label="check"
                />
              </box>
              <label className="swatch-label" label={theme.label} />
            </box>
          </button>
        ))}
      </box>
    </box>
  );
}

function QuickTogglePill(props: {
  icon: string | ReturnType<typeof bind>;
  title: string;
  subtitle: string | ReturnType<typeof bind>;
  active: ReturnType<typeof bind>;
  onClick: () => void;
}) {
  return (
    <button
      hexpand
      className={props.active.as((on: boolean) => (on ? "qs-pill active" : "qs-pill"))}
      onClicked={props.onClick}
    >
      <box spacing={10} valign={Gtk.Align.CENTER}>
        <label className="ms-icon" label={props.icon} />
        <box vertical valign={Gtk.Align.CENTER} hexpand>
          <label className="qs-pill-title" xalign={0} truncate label={props.title} />
          <label className="qs-pill-sub" xalign={0} truncate label={props.subtitle} />
        </box>
      </box>
    </button>
  );
}

function TogglesGrid() {
  const network = Network.get_default();
  const wifi = network.wifi;
  const bluetooth = Bluetooth.get_default();
  const notifd = Notifd.get_default();
  const powerProfiles = PowerProfiles.get_default();

  const cyclePowerProfile = () => {
    const order = ["power-saver", "balanced", "performance"];
    const cur = powerProfiles.activeProfile || "balanced";
    const next = order[(order.indexOf(cur) + 1) % order.length];
    powerProfiles.activeProfile = next;
  };

  return (
    <box vertical spacing={8}>
      <box homogeneous spacing={8}>
        {wifi ? (
          <QuickTogglePill
            icon={bind(wifi, "enabled").as((e) => (e ? "wifi" : "wifi_off"))}
            title="Wi-Fi"
            subtitle={bind(wifi, "ssid").as((s) => s || (wifi.enabled ? "Disconnected" : "Off"))}
            active={bind(wifi, "enabled")}
            onClick={() => {
              wifi.enabled = !wifi.enabled;
            }}
          />
        ) : (
          <QuickTogglePill
            icon="lan"
            title="Network"
            subtitle="Ethernet"
            active={bind(network, "primary").as((p) => p === Network.Primary.WIRED)}
            onClick={() => execAsync(["nm-connection-editor"]).catch(() => {})}
          />
        )}

        <QuickTogglePill
          icon={bind(bluetooth, "isPowered").as((p) => (p ? "bluetooth" : "bluetooth_disabled"))}
          title="Bluetooth"
          subtitle={bind(bluetooth, "isPowered").as((p) => (p ? "Active" : "Off"))}
          active={bind(bluetooth, "isPowered")}
          onClick={() => bluetooth.toggle()}
        />
      </box>

      <box homogeneous spacing={8}>
        <QuickTogglePill
          icon={bind(notifd, "dontDisturb").as((d) => (d ? "do_not_disturb_on" : "notifications"))}
          title="Do Not Disturb"
          subtitle={bind(notifd, "dontDisturb").as((d) => (d ? "Silenced" : "Allowing"))}
          active={bind(notifd, "dontDisturb")}
          onClick={() => {
            notifd.dontDisturb = !notifd.dontDisturb;
          }}
        />

        <QuickTogglePill
          icon="bedtime"
          title="Night Light"
          subtitle={bind(nightLightEnabled).as((on) => (on ? "4200K Warm" : "Off"))}
          active={bind(nightLightEnabled)}
          onClick={toggleNightLight}
        />
      </box>

      {/* Power Profile full-width MD3 pill */}
      <QuickTogglePill
        icon={bind(powerProfiles, "activeProfile").as((p) =>
          p === "performance" ? "bolt" : p === "power-saver" ? "eco" : "speed"
        )}
        title="Power Profile"
        subtitle={bind(powerProfiles, "activeProfile").as((p) => {
          if (p === "performance") return "Performance";
          if (p === "power-saver") return "Power Saver";
          return "Balanced";
        })}
        active={bind(powerProfiles, "activeProfile").as((p) => p !== "power-saver")}
        onClick={cyclePowerProfile}
      />
    </box>
  );
}

function SlidersCard() {
  const wp = Wp.get_default();
  const audio = wp?.audio;
  const speaker = audio?.defaultSpeaker;
  const showSinks = Variable(false);

  return (
    <box vertical className="md3-subcard sliders-card" spacing={10} onDestroy={() => showSinks.drop()}>
      {speaker && (
        <box vertical spacing={6}>
          <box spacing={8} valign={Gtk.Align.CENTER}>
            <button
              className="icon-ghost-btn"
              tooltipText="Toggle mute"
              onClicked={() => {
                speaker.mute = !speaker.mute;
              }}
            >
              <label
                className="ms-icon small accent"
                label={bind(speaker, "mute").as((m) => (m ? "volume_off" : "volume_up"))}
              />
            </button>

            <slider
              className="md3-slider"
              hexpand
              value={bind(speaker, "volume")}
              onDragged={({ value }) => {
                speaker.volume = value;
              }}
            />

            <label
              className="mono small-text slider-val"
              label={bind(speaker, "volume").as((v) => `${Math.round(v * 100)}%`)}
            />

            <button
              className="icon-ghost-btn"
              tooltipText="Select audio output device"
              onClicked={() => showSinks.set(!showSinks.get())}
            >
              <label
                className="ms-icon small"
                label={bind(showSinks).as((open) => (open ? "expand_less" : "expand_more"))}
              />
            </button>
          </box>

          {/* Collapsible Audio Output Sink Selector */}
          <revealer revealChild={bind(showSinks)} transitionType={Gtk.RevealerTransitionType.SLIDE_DOWN}>
            <box vertical className="sink-list" spacing={4}>
              {audio &&
                bind(audio, "speakers").as((sinks) =>
                  sinks.map((sink) => (
                    <button
                      className={bind(sink, "isDefault").as((def) =>
                        def ? "sink-item active" : "sink-item"
                      )}
                      onClicked={() => sink.set_is_default(true)}
                    >
                      <box spacing={8}>
                        <label
                          className="ms-icon small"
                          label={bind(sink, "isDefault").as((def) =>
                            def ? "radio_button_checked" : "radio_button_unchecked"
                          )}
                        />
                        <label
                          xalign={0}
                          truncate
                          hexpand
                          label={bind(sink, "description").as((d) => d || sink.name || "Output")}
                        />
                      </box>
                    </button>
                  ))
                )}
            </box>
          </revealer>
        </box>
      )}

      {/* Display Brightness Slider */}
      {backlightAvailable && (
        <box spacing={8} valign={Gtk.Align.CENTER}>
          <label className="ms-icon small accent" label="brightness_6" />
          <slider
            className="md3-slider"
            hexpand
            min={0.05}
            max={1}
            value={bind(brightnessLevel).as((b) => b / 100)}
            onDragged={({ value }) => {
              const pct = Math.round(value * 100);
              brightnessLevel.set(pct);
              setBrightnessPercent(pct);
            }}
          />
          <label
            className="mono small-text slider-val"
            label={bind(brightnessLevel).as((b) => `${b}%`)}
          />
        </box>
      )}
    </box>
  );
}

function NotificationCenter() {
  const notifd = Notifd.get_default();

  return (
    <box vertical className="md3-subcard notif-center" spacing={8}>
      <box>
        <box spacing={6} hexpand>
          <label className="ms-icon small accent" label="notifications" />
          <label className="subcard-title" label="Notifications" />
        </box>
        <button
          className="text-btn"
          visible={bind(notifd, "notifications").as((n) => n.length > 0)}
          onClicked={() => {
            notifd.notifications.forEach((n) => n.dismiss());
          }}
        >
          <label label="Clear all" />
        </button>
      </box>

      <scrollable
        vscroll={Gtk.PolicyType.AUTOMATIC}
        hscroll={Gtk.PolicyType.NEVER}
        className="notif-scroll"
      >
        <box vertical spacing={6}>
          {bind(notifd, "notifications").as((list) => {
            if (list.length === 0) {
              return (
                <label className="muted-text empty-notif" label="All caught up — no notifications" />
              );
            }
            return list
              .slice()
              .sort((a, b) => b.time - a.time)
              .map((n) => (
                <box className="notif-center-item" spacing={8}>
                  <box vertical hexpand spacing={2}>
                    <box spacing={6}>
                      <label className="notif-app" xalign={0} label={n.appName || "System"} />
                      <label className="notif-summary" xalign={0} truncate hexpand label={n.summary} />
                    </box>
                    {n.body && (
                      <label className="notif-body" xalign={0} wrap label={n.body} />
                    )}
                  </box>
                  <button className="icon-ghost-btn" valign={Gtk.Align.START} onClicked={() => n.dismiss()}>
                    <label className="ms-icon small muted" label="close" />
                  </button>
                </box>
              ));
          })}
        </box>
      </scrollable>
    </box>
  );
}

export default function QuickSettings(gdkmonitor: Gdk.Monitor) {
  const { TOP, RIGHT } = Astal.WindowAnchor;

  return (
    <window
      name="ags-quicksettings"
      className="QuickSettings"
      gdkmonitor={gdkmonitor}
      anchor={TOP | RIGHT}
      marginTop={14}
      marginRight={12}
      layer={Astal.Layer.TOP}
      keymode={Astal.Keymode.ON_DEMAND}
      visible={bind(quickSettingsVisible)}
      application={App}
      onKeyPressEvent={(_self, event) => {
        if (event.get_keyval()[1] === Gdk.KEY_Escape) {
          quickSettingsVisible.set(false);
        }
      }}
    >
      <box vertical className="qs-shell" spacing={12}>
        {/* Top Row: Title + Lock / Suspend / Power */}
        <box className="qs-header" spacing={8}>
          <label className="panel-heading" hexpand xalign={0} label="Quick Settings" />
          <button
            className="md3-tonal-icon-btn small"
            tooltipText="Lock Screen (Super + L)"
            onClicked={() => {
              quickSettingsVisible.set(false);
              execAsync(["hyprlock"]).catch(() => {});
            }}
          >
            <label className="ms-icon small" label="lock" />
          </button>
          <button
            className="md3-tonal-icon-btn small"
            tooltipText="Suspend"
            onClicked={() => execAsync(["systemctl", "suspend"]).catch(() => {})}
          >
            <label className="ms-icon small" label="dark_mode" />
          </button>
          <button
            className="md3-tonal-icon-btn small danger"
            tooltipText="Power Off"
            onClicked={() => execAsync(["systemctl", "poweroff"]).catch(() => {})}
          >
            <label className="ms-icon small" label="power_settings_new" />
          </button>
        </box>

        <ThemePickerCard />
        <TogglesGrid />
        <SlidersCard />
        <NotificationCenter />
      </box>
    </window>
  );
}
