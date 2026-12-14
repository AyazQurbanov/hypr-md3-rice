import { Variable, execAsync } from "astal";
import { SCRIPTS_DIR, getStoredTheme, getBrightnessPercent, hasBacklight } from "./utils";

export const activeTheme = Variable<string>(getStoredTheme());
export const dashboardVisible = Variable<boolean>(false);
export const dashboardPinned = Variable<boolean>(false);
export const quickSettingsVisible = Variable<boolean>(false);

export const nightLightEnabled = Variable<boolean>(false);
export const backlightAvailable = hasBacklight();
export const brightnessLevel = Variable<number>(backlightAvailable ? getBrightnessPercent() : 100);

export interface OsdPayload {
  visible: boolean;
  icon: string;
  label: string;
  value: number; // 0..1
  muted?: boolean;
}

export const osdState = Variable<OsdPayload>({
  visible: false,
  icon: "volume_up",
  label: "Volume",
  value: 0.5,
  muted: false,
});

let osdHideTimer: ReturnType<typeof setTimeout> | null = null;

export function showOsd(payload: Omit<OsdPayload, "visible">): void {
  osdState.set({ ...payload, visible: true });
  if (osdHideTimer) clearTimeout(osdHideTimer);
  osdHideTimer = setTimeout(() => {
    osdState.set({ ...osdState.get(), visible: false });
  }, 1800);
}

export function toggleDashboard(): void {
  const next = !dashboardVisible.get();
  if (next && !dashboardPinned.get()) {
    quickSettingsVisible.set(false);
  }
  dashboardVisible.set(next);
}

export function toggleQuickSettings(): void {
  const next = !quickSettingsVisible.get();
  if (next && !dashboardPinned.get()) {
    dashboardVisible.set(false);
  }
  quickSettingsVisible.set(next);
}

export async function refreshNightLight(): Promise<void> {
  try {
    const out = (await execAsync(["bash", `${SCRIPTS_DIR}/night-light.sh`, "status"])).trim();
    nightLightEnabled.set(out === "on");
  } catch {
    nightLightEnabled.set(false);
  }
}

export async function toggleNightLight(): Promise<void> {
  try {
    const out = (await execAsync(["bash", `${SCRIPTS_DIR}/night-light.sh`, "toggle"])).trim();
    nightLightEnabled.set(out === "on");
  } catch (err) {
    console.error("[night-light] Toggle error:", err);
  }
}

refreshNightLight();
