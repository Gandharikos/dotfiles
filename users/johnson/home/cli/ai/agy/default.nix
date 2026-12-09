{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.agy;
  agyRexResume = pkgs.writeScript "agy-rex-resume" ''
    #!${pkgs.python3}/bin/python3
    import base64
    import hashlib
    import json
    import os
    import subprocess
    import sys
    import time


    def find_agy_pid() -> int:
        pid = os.getppid()
        seen = set()
        while pid > 1 and pid not in seen:
            seen.add(pid)
            out = subprocess.check_output(
                ["ps", "-o", "ppid=,comm=", "-p", str(pid)],
                text=True,
                stderr=subprocess.DEVNULL,
            ).strip()
            if not out:
                break
            parts = out.split(None, 1)
            if len(parts) != 2:
                break
            ppid_str, comm = parts
            if os.path.basename(comm.strip()) == "agy":
                return pid
            pid = int(ppid_str)
        return os.getppid()


    def main() -> None:
        try:
            token = os.environ.get("OSC7577_TOKEN", "")
            if not token:
                return
            raw = sys.stdin.read()
            if not raw.strip():
                return
            payload = json.loads(raw)
            conv_id = payload.get("conversationId", "")
            if not conv_id:
                return

            pid = find_agy_pid()
            argv = ["agy", "--conversation", conv_id]
            encoded = ",".join(
                base64.b64encode(arg.encode("utf-8")).decode("ascii") for arg in argv
            )
            body = f"pid={pid}:time={int(time.time())}:argv={encoded}"
            mac = hashlib.sha256(f"{body}:{token}".encode("utf-8")).hexdigest()
            seq = f"\x1b]7577;{body}:mac={mac}\x1b\\".encode("ascii")

            with open("/dev/tty", "wb", buffering=0) as tty:
                tty.write(seq)
        except Exception:
            pass
        finally:
            sys.stdout.write("{}\n")
            sys.stdout.flush()


    if __name__ == "__main__":
        main()
  '';
in
{
  options.my.agy.enable = lib.mkEnableOption "agy";

  config = lib.mkIf cfg.enable {
    programs.antigravity-cli = {
      enable = true;
      mutableSettings = true;
      enableMcpIntegration = config.my.mcp.enable or false;
    };

    home.file.".gemini/config/hooks.json".text = builtins.toJSON {
      rex-resume = {
        SessionStart = [
          {
            type = "command";
            command = "exec ${agyRexResume}";
            timeout = 5;
          }
        ];
        PreInvocation = [
          {
            type = "command";
            command = "exec ${agyRexResume}";
            timeout = 5;
          }
        ];
      };
    };
  };
}
