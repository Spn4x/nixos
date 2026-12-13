{ pkgs, ... }:

let
  obexAgent = pkgs.writeScriptBin "obex-agent" ''
    #!${pkgs.python3.withPackages (ps: [ ps.dbus-python ps.pygobject3 ])}/bin/python3
    import dbus
    import dbus.service
    import dbus.mainloop.glib
    from gi.repository import GLib
    import subprocess
    import os
    import time

    AGENT_PATH = "/org/bluez/obex/agent"

    class Rejected(dbus.DBusException):
        _dbus_error_name = "org.bluez.obex.Error.Rejected"

    class Agent(dbus.service.Object):
        def __init__(self, bus):
            super().__init__(bus, AGENT_PATH)
            self.bus = bus

        @dbus.service.method("org.bluez.obex.Agent1", in_signature="o", out_signature="s")
        def AuthorizePush(self, path):
            obj = self.bus.get_object("org.bluez.obex", path)
            props = dbus.Interface(obj, "org.freedesktop.DBus.Properties")
            transfer = props.GetAll("org.bluez.obex.Transfer1")

            name = str(transfer.get("Name", "file"))
            size = int(transfer.get("Size", 0))

            if size > 1048576:
                size_str = f"{size / 1048576:.1f} MB"
            elif size > 1024:
                size_str = f"{size / 1024:.1f} KB"
            elif size > 0:
                size_str = f"{size} B"
            else:
                size_str = ""

            body = f"Incoming: {name}" + (f" ({size_str})" if size_str else "")

            cmd = [
                "${pkgs.libnotify}/bin/notify-send",
                "-a", "Bluetooth",
                "-i", "bluetooth",
                "-u", "critical",
                "-A", "accept=Accept",
                "-A", "reject=Decline",
                "Bluetooth File Transfer",
                body
            ]

            try:
                res = subprocess.run(cmd, stdout=subprocess.PIPE, text=True, timeout=60)
                action = res.stdout.strip()
            except Exception:
                action = "reject"

            if action == "accept":
                downloads = os.path.expanduser("~/Downloads")
                return os.path.join(downloads, name)
            else:
                raise Rejected("Transfer rejected by user")

        @dbus.service.method("org.bluez.obex.Agent1", in_signature="", out_signature="")
        def Release(self):
            pass

        @dbus.service.method("org.bluez.obex.Agent1", in_signature="", out_signature="")
        def Cancel(self):
            pass

    if __name__ == "__main__":
        dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
        bus = dbus.SessionBus()

        agent = Agent(bus)

        # Connect to BlueZ's official OBEX daemon
        registered = False
        for _ in range(15):
            try:
                manager = dbus.Interface(
                    bus.get_object("org.bluez.obex", "/org/bluez/obex"),
                    "org.bluez.obex.AgentManager1"
                )
                manager.RegisterAgent(AGENT_PATH)
                registered = True
                break
            except dbus.DBusException:
                time.sleep(1)

        if not registered:
            exit(1)

        loop = GLib.MainLoop()
        try:
            loop.run()
        except KeyboardInterrupt:
            manager.UnregisterAgent(AGENT_PATH)
  '';
in
{
  # Only define our notification agent; let BlueZ provide its own official obex.service!
  systemd.user.services.obex-agent = {
    description = "Bluetooth OBEX Notification Agent";
    wants = [ "obex.service" ];
    after = [ "obex.service" ];
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${obexAgent}/bin/obex-agent";
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };
}