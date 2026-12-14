import { App, Astal, Gdk, Gtk } from "astal/gtk3";
import { Variable, bind, execAsync } from "astal";
import Mpris from "gi://AstalMpris";
import {
  activeTheme,
  dashboardPinned,
  dashboardVisible,
} from "../lib/state";
import {
  SCRIPTS_DIR,
  STATE_DIR,
  formatTime,
  readFileSafe,
  writeFileSafe,
} from "../lib/utils";

interface SysStats {
  cpu: number;
  cpu_temp: number;
  ram: number;
  ram_used: string;
  ram_total: string;
  gpu: number;
  gpu_temp: number;
  gpu_vendor: string;
  disk: number;
  disk_used: string;
  disk_total: string;
}

interface WeatherData {
  city: string;
  temp: number;
  feels_like: number;
  humidity: number;
  wind_kmh: number;
  condition: string;
  icon: string;
}

interface ClipEntry {
  id: string;
  preview: string;
}

const DEFAULT_STATS: SysStats = {
  cpu: 0,
  cpu_temp: 0,
  ram: 0,
  ram_used: "0.0",
  ram_total: "0.0",
  gpu: 0,
  gpu_temp: 0,
  gpu_vendor: "none",
  disk: 0,
  disk_used: "0",
  disk_total: "0",
};

const DEFAULT_WEATHER: WeatherData = {
  city: "Loading...",
  temp: 0,
  feels_like: 0,
  humidity: 0,
  wind_kmh: 0,
  condition: "Fetching weather",
  icon: "partly_cloudy_day",
};

const sysStats = Variable<SysStats>(DEFAULT_STATS).poll(
  2500,
  ["bash", `${SCRIPTS_DIR}/sys-monitor.sh`],
  (out) => {
    try {
      return JSON.parse(out) as SysStats;
    } catch {
      return DEFAULT_STATS;
    }
  }
);

const weather = Variable<WeatherData>(DEFAULT_WEATHER).poll(
  1200_000,
  ["bash", `${SCRIPTS_DIR}/weather.sh`],
  (out) => {
    try {
      return JSON.parse(out) as WeatherData;
    } catch {
      return DEFAULT_WEATHER;
    }
  }
);

const bigClock = Variable({ time: "00:00", seconds: "00", date: "" }).poll(1000, () => {
  const now = new Date();
  return {
    time: `${String(now.getHours()).padStart(2, "0")}:${String(now.getMinutes()).padStart(2, "0")}`,
    seconds: String(now.getSeconds()).padStart(2, "0"),
    date: now.toLocaleDateString("en-US", {
      weekday: "long",
      day: "numeric",
      month: "long",
    }),
  };
});

function GaugeRing(props: {
  title: string;
  icon: string;
  value: ReturnType<typeof bind>;
  percentText: ReturnType<typeof bind>;
  subText: ReturnType<typeof bind>;
}) {
  return (
    <box vertical className="gauge-tile" halign={Gtk.Align.CENTER} spacing={6}>
      <circularprogress
        className="md3-ring"
        value={props.value}
        rounded={true}
        startAt={0.75}
        endAt={0.75}
      >
        <box vertical valign={Gtk.Align.CENTER} halign={Gtk.Align.CENTER}>
          <label className="ms-icon small accent" label={props.icon} />
          <label className="gauge-pct mono" label={props.percentText} />
        </box>
      </circularprogress>
      <label className="gauge-title" label={props.title} />
      <label className="gauge-sub mono" label={props.subText} />
    </box>
  );
}

function SystemMonitorCard() {
  return (
    <box vertical className="md3-card sys-card" spacing={14}>
      <box className="card-header">
        <box spacing={8} hexpand>
          <label className="ms-icon accent" label="monitoring" />
          <label className="card-title" label="System Monitor" />
        </box>
        <label
          className="chip mono"
          label={bind(sysStats).as((s) =>
            s.gpu_vendor !== "none" ? `${s.gpu_vendor} GPU` : "Integrated"
          )}
        />
      </box>

      {/* Circular gauges for CPU, RAM, GPU */}
      <box homogeneous spacing={10}>
        <GaugeRing
          title="CPU"
          icon="memory"
          value={bind(sysStats).as((s) => Math.min(s.cpu / 100, 1))}
          percentText={bind(sysStats).as((s) => `${s.cpu}%`)}
          subText={bind(sysStats).as((s) => `${s.cpu_temp}°C`)}
        />
        <GaugeRing
          title="RAM"
          icon="developer_board"
          value={bind(sysStats).as((s) => Math.min(s.ram / 100, 1))}
          percentText={bind(sysStats).as((s) => `${s.ram}%`)}
          subText={bind(sysStats).as((s) => `${s.ram_used}/${s.ram_total}G`)}
        />
        <GaugeRing
          title="GPU"
          icon="sports_esports"
          value={bind(sysStats).as((s) => Math.min(s.gpu / 100, 1))}
          percentText={bind(sysStats).as((s) => `${s.gpu}%`)}
          subText={bind(sysStats).as((s) => `${s.gpu_temp}°C`)}
        />
      </box>

      {/* Linear progress bars: Disk + Thermals */}
      <box vertical spacing={6} className="linear-metric">
        <box>
          <label className="metric-label" hexpand xalign={0} label="Root Storage (/)" />
          <label
            className="metric-value mono"
            label={bind(sysStats).as((s) => `${s.disk_used} / ${s.disk_total} GB (${s.disk}%)`)}
          />
        </box>
        <levelbar
          className="md3-levelbar"
          value={bind(sysStats).as((s) => Math.min(s.disk / 100, 1))}
        />
      </box>
    </box>
  );
}

function MediaPlayerCard() {
  const mpris = Mpris.get_default();

  return (
    <box vertical className="md3-card media-card" spacing={12}>
      <box className="card-header">
        <box spacing={8} hexpand>
          <label className="ms-icon accent" label="music_note" />
          <label className="card-title" label="Now Playing" />
        </box>
        <label className="chip" label="MPRIS" />
      </box>

      {bind(mpris, "players").as((players) => {
        const player = players.find((p) => p.playbackStatus === Mpris.PlaybackStatus.PLAYING) || players[0];

        if (!player) {
          return (
            <box vertical valign={Gtk.Align.CENTER} halign={Gtk.Align.CENTER} className="empty-state" vexpand spacing={6}>
              <label className="ms-icon large muted" label="headphones" />
              <label className="muted-text" label="No active media players" />
            </box>
          );
        }

        const coverCss = bind(player, "coverArt").as((art) =>
          art && art.startsWith("/") && !/["'()\r\n\\]/.test(art)
            ? `background-image: url("file://${art}");`
            : ""
        );
        const posRatio = Variable.derive(
          [bind(player, "position"), bind(player, "length")],
          (pos, len) => (len > 0 ? Math.min(Math.max(pos / len, 0), 1) : 0)
        );
        const playIcon = bind(player, "playbackStatus").as((s) =>
          s === Mpris.PlaybackStatus.PLAYING ? "pause" : "play_arrow"
        );

        return (
          <box vertical spacing={12} onDestroy={() => posRatio.drop()}>
            <box spacing={14}>
              <box className="album-art" css={coverCss} valign={Gtk.Align.CENTER}>
                <label
                  className="ms-icon large muted"
                  visible={bind(player, "coverArt").as((a) => !a)}
                  label="album"
                />
              </box>
              <box vertical valign={Gtk.Align.CENTER} hexpand spacing={4}>
                <label
                  className="media-title"
                  xalign={0}
                  truncate
                  label={bind(player, "title").as((t) => t || "Unknown Track")}
                />
                <label
                  className="media-artist"
                  xalign={0}
                  truncate
                  label={bind(player, "artist").as((a) => a || player.identity || "Unknown Artist")}
                />
                <label
                  className="chip small-chip"
                  halign={Gtk.Align.START}
                  label={bind(player, "identity").as((id) => id || "Player")}
                />
              </box>
            </box>

            {/* Interactive MD3 progress slider */}
            <box vertical spacing={2}>
              <slider
                className="md3-slider"
                hexpand
                value={bind(posRatio)}
                onDragged={({ value }) => {
                  if (player.length > 0) {
                    player.position = value * player.length;
                  }
                }}
              />
              <box>
                <label
                  className="mono small-text muted-text"
                  hexpand
                  xalign={0}
                  label={bind(player, "position").as(formatTime)}
                />
                <label
                  className="mono small-text muted-text"
                  xalign={1}
                  label={bind(player, "length").as(formatTime)}
                />
              </box>
            </box>

            {/* MD3 Tonal + Filled transport controls */}
            <box halign={Gtk.Align.CENTER} spacing={12}>
              <button
                className="md3-tonal-icon-btn"
                tooltipText="Previous"
                onClicked={() => player.previous()}
              >
                <label className="ms-icon" label="skip_previous" />
              </button>
              <button
                className="md3-filled-icon-btn"
                tooltipText="Play / Pause"
                onClicked={() => player.play_pause()}
              >
                <label className="ms-icon" label={playIcon} />
              </button>
              <button
                className="md3-tonal-icon-btn"
                tooltipText="Next"
                onClicked={() => player.next()}
              >
                <label className="ms-icon" label="skip_next" />
              </button>
            </box>
          </box>
        );
      })}
    </box>
  );
}

function CalendarGrid() {
  const monthOffset = Variable(0);
  const weekDays = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"];

  return (
    <box vertical className="calendar-box" spacing={8} onDestroy={() => monthOffset.drop()}>
      {bind(monthOffset).as((offset) => {
        const now = new Date();
        const target = new Date(now.getFullYear(), now.getMonth() + offset, 1);
        const year = target.getFullYear();
        const month = target.getMonth();
        const monthName = target.toLocaleDateString("en-US", { month: "long", year: "numeric" });

        const firstWeekday = (target.getDay() + 6) % 7; // Monday = 0
        const daysInMonth = new Date(year, month + 1, 0).getDate();
        const cells: Array<number | null> = [];
        for (let i = 0; i < firstWeekday; i++) cells.push(null);
        for (let d = 1; d <= daysInMonth; d++) cells.push(d);
        while (cells.length % 7 !== 0) cells.push(null);

        const rows: Array<Array<number | null>> = [];
        for (let i = 0; i < cells.length; i += 7) {
          rows.push(cells.slice(i, i + 7));
        }

        const isCurrentMonth = year === now.getFullYear() && month === now.getMonth();
        const today = now.getDate();

        return (
          <box vertical spacing={6}>
            <box className="cal-header">
              <label className="cal-month" hexpand xalign={0} label={monthName} />
              <box spacing={4}>
                <button
                  className="icon-ghost-btn"
                  tooltipText="Previous month"
                  onClicked={() => monthOffset.set(monthOffset.get() - 1)}
                >
                  <label className="ms-icon small" label="chevron_left" />
                </button>
                <button
                  className="icon-ghost-btn"
                  tooltipText="Today"
                  onClicked={() => monthOffset.set(0)}
                >
                  <label className="ms-icon small" label="today" />
                </button>
                <button
                  className="icon-ghost-btn"
                  tooltipText="Next month"
                  onClicked={() => monthOffset.set(monthOffset.get() + 1)}
                >
                  <label className="ms-icon small" label="chevron_right" />
                </button>
              </box>
            </box>

            <box homogeneous className="cal-weekdays">
              {weekDays.map((wd) => (
                <label className="cal-wd mono" label={wd} />
              ))}
            </box>

            {rows.map((row) => (
              <box homogeneous spacing={2}>
                {row.map((day) => {
                  const isToday = isCurrentMonth && day === today;
                  return (
                    <label
                      className={
                        day === null
                          ? "cal-day empty"
                          : isToday
                            ? "cal-day today mono"
                            : "cal-day mono"
                      }
                      label={day === null ? "" : String(day)}
                    />
                  );
                })}
              </box>
            ))}
          </box>
        );
      })}
    </box>
  );
}

function ClockWeatherCard() {
  const refreshWeather = () => {
    execAsync(["bash", `${SCRIPTS_DIR}/weather.sh`, "--force"])
      .then((out) => {
        try {
          weather.set(JSON.parse(out) as WeatherData);
        } catch {
          // ignore malformed output
        }
      })
      .catch(() => {});
  };

  return (
    <box vertical className="md3-card clock-weather-card" spacing={14}>
      {/* Expressive MD3 Clock + Weather Row */}
      <box spacing={14}>
        <box vertical hexpand valign={Gtk.Align.CENTER}>
          <box spacing={6} valign={Gtk.Align.BASELINE}>
            <label className="display-clock mono" label={bind(bigClock).as((c) => c.time)} />
            <label className="clock-seconds mono" label={bind(bigClock).as((c) => c.seconds)} />
          </box>
          <label className="clock-date" xalign={0} label={bind(bigClock).as((c) => c.date)} />
        </box>

        <box vertical className="weather-pill" spacing={4} valign={Gtk.Align.CENTER}>
          <box spacing={8} valign={Gtk.Align.CENTER}>
            <label className="ms-icon large accent" label={bind(weather).as((w) => w.icon)} />
            <label className="weather-temp mono" label={bind(weather).as((w) => `${w.temp}°C`)} />
            <button className="icon-ghost-btn" tooltipText="Refresh weather" onClicked={refreshWeather}>
              <label className="ms-icon small" label="refresh" />
            </button>
          </box>
          <label
            className="weather-cond"
            xalign={0}
            label={bind(weather).as((w) => `${w.city} · ${w.condition}`)}
          />
          <label
            className="weather-meta mono"
            xalign={0}
            label={bind(weather).as((w) => `Feels ${w.feels_like}° · ${w.humidity}% · ${w.wind_kmh} km/h`)}
          />
        </box>
      </box>

      <CalendarGrid />
    </box>
  );
}

function ClipboardNotesCard() {
  const activeTab = Variable<"clipboard" | "notes">("clipboard");
  const clipItems = Variable<ClipEntry[]>([]);
  const notesPath = `${STATE_DIR}/notes.json`;

  const loadNotes = (): string[] => {
    try {
      const parsed = JSON.parse(readFileSafe(notesPath, "[]"));
      return Array.isArray(parsed) ? parsed : [];
    } catch {
      return [];
    }
  };

  const notes = Variable<string[]>(loadNotes());
  const noteInput = Variable("");

  const saveNotes = (list: string[]) => {
    notes.set(list);
    writeFileSafe(notesPath, JSON.stringify(list, null, 2));
  };

  const refreshClips = () => {
    execAsync(["bash", `${SCRIPTS_DIR}/clipboard.sh`, "list-json", "6"])
      .then((out) => {
        try {
          const parsed = JSON.parse(out);
          clipItems.set(Array.isArray(parsed) ? parsed : []);
        } catch {
          clipItems.set([]);
        }
      })
      .catch(() => clipItems.set([]));
  };

  dashboardVisible.subscribe((vis) => {
    if (vis) refreshClips();
  });
  refreshClips();

  return (
    <box
      vertical
      className="md3-card clip-card"
      spacing={12}
      onDestroy={() => {
        activeTab.drop();
        clipItems.drop();
        notes.drop();
        noteInput.drop();
      }}
    >
      <box className="card-header" spacing={8}>
        <box className="segmented-control" spacing={4} hexpand>
          <button
            hexpand
            className={bind(activeTab).as((t) => (t === "clipboard" ? "seg-btn active" : "seg-btn"))}
            onClicked={() => {
              activeTab.set("clipboard");
              refreshClips();
            }}
          >
            <box halign={Gtk.Align.CENTER} spacing={6}>
              <label className="ms-icon small" label="content_paste" />
              <label label="Clipboard" />
            </box>
          </button>
          <button
            hexpand
            className={bind(activeTab).as((t) => (t === "notes" ? "seg-btn active" : "seg-btn"))}
            onClicked={() => activeTab.set("notes")}
          >
            <box halign={Gtk.Align.CENTER} spacing={6}>
              <label className="ms-icon small" label="edit_note" />
              <label label="Quick Notes" />
            </box>
          </button>
        </box>

        <button
          className="icon-ghost-btn"
          tooltipText="Refresh clipboard"
          visible={bind(activeTab).as((t) => t === "clipboard")}
          onClicked={refreshClips}
        >
          <label className="ms-icon small" label="refresh" />
        </button>
      </box>

      {/* Clipboard View */}
      <box vertical spacing={6} visible={bind(activeTab).as((t) => t === "clipboard")} vexpand>
        {bind(clipItems).as((items) => {
          if (items.length === 0) {
            return (
              <box vertical valign={Gtk.Align.CENTER} halign={Gtk.Align.CENTER} vexpand className="empty-state">
                <label className="muted-text" label="Clipboard history is empty" />
              </box>
            );
          }
          return (
            <box vertical spacing={6}>
              {items.map((item) => (
                <box className="clip-row" spacing={6}>
                  <button
                    className="clip-copy-btn"
                    hexpand
                    tooltipText="Click to copy"
                    onClicked={() => {
                      execAsync(["bash", `${SCRIPTS_DIR}/clipboard.sh`, "copy", item.id]).catch(() => {});
                    }}
                  >
                    <label className="clip-preview" xalign={0} truncate label={item.preview} />
                  </button>
                  <button
                    className="icon-ghost-btn"
                    tooltipText="Delete entry"
                    onClicked={() => {
                      execAsync(["bash", `${SCRIPTS_DIR}/clipboard.sh`, "delete", item.id])
                        .then(refreshClips)
                        .catch(() => {});
                    }}
                  >
                    <label className="ms-icon small muted" label="close" />
                  </button>
                </box>
              ))}
            </box>
          );
        })}
      </box>

      {/* Quick Notes View */}
      <box vertical spacing={8} visible={bind(activeTab).as((t) => t === "notes")} vexpand>
        <box spacing={6}>
          <entry
            className="md3-entry"
            hexpand
            placeholderText="Add a quick note..."
            text={bind(noteInput)}
            onChanged={(self) => noteInput.set(self.text)}
            onActivate={() => {
              const txt = noteInput.get().trim();
              if (!txt) return;
              saveNotes([txt, ...notes.get()].slice(0, 8));
              noteInput.set("");
            }}
          />
          <button
            className="md3-tonal-icon-btn small"
            tooltipText="Add note"
            onClicked={() => {
              const txt = noteInput.get().trim();
              if (!txt) return;
              saveNotes([txt, ...notes.get()].slice(0, 8));
              noteInput.set("");
            }}
          >
            <label className="ms-icon small" label="add" />
          </button>
        </box>

        <box vertical spacing={6}>
          {bind(notes).as((list) =>
            list.length === 0 ? (
              <label className="muted-text empty-state" label="No saved notes yet" />
            ) : (
              list.map((note, idx) => (
                <box className="clip-row" spacing={6}>
                  <label className="clip-preview" hexpand xalign={0} truncate label={note} />
                  <button
                    className="icon-ghost-btn"
                    tooltipText="Remove note"
                    onClicked={() => saveNotes(notes.get().filter((_, i) => i !== idx))}
                  >
                    <label className="ms-icon small muted" label="check" />
                  </button>
                </box>
              ))
            )
          )}
        </box>
      </box>
    </box>
  );
}

export default function Dashboard(gdkmonitor: Gdk.Monitor) {
  const { TOP } = Astal.WindowAnchor;

  return (
    <window
      name="ags-dashboard"
      className="Dashboard"
      gdkmonitor={gdkmonitor}
      anchor={TOP}
      marginTop={14}
      layer={bind(dashboardPinned).as((pin) => (pin ? Astal.Layer.BOTTOM : Astal.Layer.TOP))}
      keymode={bind(dashboardPinned).as((pin) =>
        pin ? Astal.Keymode.NONE : Astal.Keymode.ON_DEMAND
      )}
      visible={bind(dashboardVisible)}
      application={App}
      onKeyPressEvent={(_self, event) => {
        if (event.get_keyval()[1] === Gdk.KEY_Escape && !dashboardPinned.get()) {
          dashboardVisible.set(false);
        }
      }}
    >
      <box vertical className="dashboard-shell" spacing={14}>
        {/* Dashboard Top Header */}
        <box className="dashboard-header" spacing={10}>
          <box spacing={8} hexpand>
            <label className="ms-icon accent" label="dashboard" />
            <label className="panel-heading" label="Desktop Dashboard" />
            <label
              className="chip mono"
              label={bind(activeTheme).as((t) => `MD3 · ${t}`)}
            />
          </box>

          <button
            className={bind(dashboardPinned).as((p) => (p ? "md3-chip-btn active" : "md3-chip-btn"))}
            tooltipText="Pin dashboard to desktop layer"
            onClicked={() => dashboardPinned.set(!dashboardPinned.get())}
          >
            <box spacing={4}>
              <label className="ms-icon small" label="push_pin" />
              <label label={bind(dashboardPinned).as((p) => (p ? "Pinned" : "Pin"))} />
            </box>
          </button>

          <button
            className="icon-ghost-btn"
            tooltipText="Close (Esc)"
            onClicked={() => {
              dashboardPinned.set(false);
              dashboardVisible.set(false);
            }}
          >
            <label className="ms-icon small" label="close" />
          </button>
        </box>

        {/* 2x2 MD3 Bento Grid */}
        <box spacing={14} homogeneous>
          <box vertical spacing={14}>
            <SystemMonitorCard />
            <MediaPlayerCard />
          </box>
          <box vertical spacing={14}>
            <ClockWeatherCard />
            <ClipboardNotesCard />
          </box>
        </box>
      </box>
    </window>
  );
}
