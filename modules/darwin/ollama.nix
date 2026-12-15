{
  config,
  lib,
  ...
}:
let
  cfg = config.dot.services.ollama;
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    launchd.user.agents.ollama = {
      serviceConfig = {
        ProgramArguments = [
          (lib.getExe cfg.package)
          "serve"
        ];
        EnvironmentVariables = {
          OLLAMA_HOST = "${cfg.host}:${toString cfg.port}";
        };
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/tmp/ollama.out.log";
        StandardErrorPath = "/tmp/ollama.err.log";
      };
    };

    system.activationScripts.postActivation.text = lib.mkIf cfg.openFirewall (
      lib.mkAfter ''
        /usr/libexec/ApplicationFirewall/socketfilterfw \
          --add "${lib.getExe cfg.package}" \
          --unblockapp "${lib.getExe cfg.package}" >/dev/null 2>&1 || true
      ''
    );
  };
}
