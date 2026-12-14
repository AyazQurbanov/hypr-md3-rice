import { App, Astal, Gdk, Gtk } from "astal/gtk3";
import { Variable, bind } from "astal";
import Notifd from "gi://AstalNotifd";

function NotificationCard({ n }: { n: Notifd.Notification }) {
  const urgencyClass =
    n.urgency === Notifd.Urgency.CRITICAL
      ? "notif-popup critical"
      : n.urgency === Notifd.Urgency.LOW
        ? "notif-popup low"
        : "notif-popup normal";

  return (
    <box vertical className={urgencyClass} spacing={8}>
      <box spacing={8} valign={Gtk.Align.CENTER}>
        <label className="ms-icon small accent" label="notifications" />
        <label className="notif-app" xalign={0} hexpand label={n.appName || "Notification"} />
        <button className="icon-ghost-btn" tooltipText="Dismiss" onClicked={() => n.dismiss()}>
          <label className="ms-icon small muted" label="close" />
        </button>
      </box>

      <box vertical spacing={4}>
        <label className="notif-summary" xalign={0} wrap label={n.summary} />
        {n.body && <label className="notif-body" xalign={0} wrap label={n.body} />}
      </box>

      {n.actions.length > 0 && (
        <box spacing={6} homogeneous>
          {n.actions.map((action) => (
            <button
              className="md3-tonal-btn"
              onClicked={() => {
                n.invoke(action.id);
                n.dismiss();
              }}
            >
              <label label={action.label} />
            </button>
          ))}
        </box>
      )}
    </box>
  );
}

export default function NotificationPopups(gdkmonitor: Gdk.Monitor) {
  const notifd = Notifd.get_default();
  const popups = Variable<Notifd.Notification[]>([]);

  const addPopup = (id: number) => {
    if (notifd.dontDisturb) return;
    const notif = notifd.get_notification(id);
    if (!notif) return;

    const current = popups.get().filter((item) => item.id !== id);
    popups.set([notif, ...current].slice(0, 4));

    const timeout = notif.urgency === Notifd.Urgency.CRITICAL ? 9000 : 5000;
    setTimeout(() => {
      popups.set(popups.get().filter((item) => item.id !== id));
    }, timeout);
  };

  const removePopup = (id: number) => {
    popups.set(popups.get().filter((item) => item.id !== id));
  };

  const notifiedSig = notifd.connect("notified", (_self, id) => addPopup(id));
  const resolvedSig = notifd.connect("resolved", (_self, id) => removePopup(id));

  const { TOP, RIGHT } = Astal.WindowAnchor;

  return (
    <window
      name={`ags-notifications-${gdkmonitor.get_model() || "main"}`}
      className="Notifications"
      gdkmonitor={gdkmonitor}
      anchor={TOP | RIGHT}
      marginTop={14}
      marginRight={12}
      layer={Astal.Layer.OVERLAY}
      exclusivity={Astal.Exclusivity.IGNORE}
      visible={bind(popups).as((list) => list.length > 0)}
      application={App}
      onDestroy={() => {
        notifd.disconnect(notifiedSig);
        notifd.disconnect(resolvedSig);
        popups.drop();
      }}
    >
      <box vertical spacing={10}>
        {bind(popups).as((list) => list.map((n) => <NotificationCard n={n} />))}
      </box>
    </window>
  );
}
