import { GLib, exec, execAsync } from "astal";

export const HOME = GLib.get_home_dir();
export const CONFIG_DIR = GLib.get_user_config_dir();
export const STATE_DIR = `${GLib.get_user_state_dir()}/hypr-md3`;
export const RICE_DIR = GLib.getenv("HYPR_MD3_DIR") || `${HOME}/.local/share/hypr-md3-rice`;
export const SCRIPTS_DIR = `${RICE_DIR}/scripts`;

export interface ThemeMeta {
  id: "graphite" | "amethyst" | "slate" | "sage" | "mocha";
  label: string;
  swatch: string;
  description: string;
}

export const THEMES: ThemeMeta[] = [
  { id: "graphite", label: "Graphite", swatch: "#E2E2E2", description: "Monochrome charcoal" },
  { id: "amethyst", label: "Amethyst", swatch: "#D0BCFF", description: "Muted plum & lavender" },
  { id: "slate",    label: "Slate",    swatch: "#A8C7FA", description: "Cool steel & blue" },
  { id: "sage",     label: "Sage",     swatch: "#A6D3B8", description: "Calm botanical sage" },
  { id: "mocha",    label: "Mocha",    swatch: "#E6C2A3", description: "Warm espresso & sand" },
];

export function readFileSafe(path: string, fallback = ""): string {
  try {
    const [ok, bytes] = GLib.file_get_contents(path);
    if (!ok || !bytes) return fallback;
    return new TextDecoder("utf-8").decode(bytes);
  } catch {
    return fallback;
  }
}

export function writeFileSafe(path: string, content: string): boolean {
  try {
    const dir = GLib.path_get_dirname(path);
    GLib.mkdir_with_parents(dir, 0o755);
    return GLib.file_set_contents(path, content);
  } catch {
    return false;
  }
}

export function getStoredTheme(): string {
  const saved = readFileSafe(`${STATE_DIR}/current-theme`, "graphite").trim();
  return THEMES.some((t) => t.id === saved) ? saved : "graphite";
}

export async function switchTheme(themeId: string): Promise<void> {
  if (!THEMES.some((t) => t.id === themeId)) {
    console.error(`[theme-switch] Rejected invalid theme id: ${themeId}`);
    return;
  }
  try {
    await execAsync(["bash", `${SCRIPTS_DIR}/theme-switch.sh`, themeId]);
  } catch (err) {
    console.error(`[theme-switch] Failed to apply ${themeId}:`, err);
  }
}

export function formatTime(seconds: number): string {
  if (!Number.isFinite(seconds) || seconds < 0) return "0:00";
  const mins = Math.floor(seconds / 60);
  const secs = Math.floor(seconds % 60);
  return `${mins}:${secs < 10 ? "0" : ""}${secs}`;
}

export function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

export function mapKeyboardLayout(rawLayout: string): string {
  const lower = (rawLayout || "").toLowerCase();
  if (lower.includes("russian") || lower.startsWith("ru")) return "RU";
  if (lower.includes("english") || lower.startsWith("us") || lower.startsWith("en")) return "EN";
  return (rawLayout || "EN").slice(0, 2).toUpperCase();
}

export function hasBacklight(): boolean {
  try {
    const out = exec(["bash", "-c", "brightnessctl -l -c backlight 2>/dev/null | grep -q backlight && echo yes || echo no"]).trim();
    return out === "yes";
  } catch {
    return false;
  }
}

export function getBrightnessPercent(): number {
  try {
    const cur = Number(exec(["brightnessctl", "g"]).trim());
    const max = Number(exec(["brightnessctl", "m"]).trim());
    if (!Number.isFinite(cur) || !Number.isFinite(max) || max <= 0) return 100;
    return clamp(Math.round((cur / max) * 100), 1, 100);
  } catch {
    return 100;
  }
}

export async function setBrightnessPercent(pct: number): Promise<void> {
  const clamped = clamp(Math.round(pct), 5, 100);
  try {
    await execAsync(["brightnessctl", "set", `${clamped}%`]);
  } catch {
    // Ignore on desktops without backlight
  }
}
