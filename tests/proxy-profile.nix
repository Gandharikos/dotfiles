# Evaluate/build only; this fixture never activates a system or decrypts credentials.
{
  backend ? "sing-box",
  hostname ? null,
  webUI ? true,
  mihomoPolicy ? null,
}:
let
  flake = builtins.getFlake ("git+file://" + toString ../.);
  lib = flake.inputs.nixpkgs.lib;
  fixture = flake.nixosConfigurations.ymir.extendModules {
    modules = [
      ({ lib, ... }: {
        networking.hostName = lib.mkForce "proxy-fixture";
        # This synthetic gateway has no enrolled Home Manager identity.
        home-manager.users = lib.mkForce { };
        dot.networking.proxy = {
          enable = lib.mkForce true;
          backend = lib.mkForce backend;
          autoStart = lib.mkForce false;
          profile = {
            tailnet = {
              domain = lib.mkForce "fixture.ts.net";
              webUI = {
                enable = lib.mkForce webUI;
                httpsPort = 2443;
              };
            }
            // lib.optionalAttrs (hostname != null) { inherit hostname; };
            ports = {
              mixed = 27890;
              dns = 21053;
              controller = 29090;
            };
          }
          // lib.optionalAttrs (mihomoPolicy != null) { mihomo.policy = mihomoPolicy; };
        };
      })
    ];
  };
  conflictingPorts = fixture.extendModules {
    modules = [
      ({ lib, ... }: {
        dot.networking.proxy.profile.ports.dns = lib.mkForce 29090;
      })
    ];
  };
  # Evaluation-only paths: runtime syntax validation is a separate core check.
  localRules = fixture.extendModules {
    modules = [
      { dot.networking.proxy.profile.singBox.ruleSetFiles.cn-domain = ../config/sing-box/config.json; }
    ];
  };
  unknownRules = fixture.extendModules {
    modules = [
      { dot.networking.proxy.profile.singBox.ruleSetFiles.unknown-tag = ../config/sing-box/config.json; }
    ];
  };
  withExtraOutbounds = fixture.extendModules {
    modules = [
      { dot.networking.proxy.profile.singBox.extraOutbounds.enable = true; }
    ];
  };
  cfg = fixture.config;
  native = backend == "sing-box";
  webUIService = "${backend}-tailnet-webui";
in
{
  unit = cfg.systemd.units."${backend}.service".unit;
  webUIUnit = cfg.systemd.units."${webUIService}.service".unit;
  program = builtins.head cfg.systemd.services.${backend}.serviceConfig.ExecStartPre;
  mihomoTemplate = if native then null else cfg.sops.templates."proxy-mihomo.yaml".content;
  checks =
    assert !cfg.dot.networking.proxy.profile.singBox.ipv4OnlyUplink;
    assert !cfg.dot.networking.proxy.profile.singBox.extraOutbounds.enable;
    assert !native || !(cfg.sops.secrets ? singbox_extra_outbounds);
    assert
      !native || withExtraOutbounds.config.sops.secrets.singbox_extra_outbounds.key == "extra_outbounds";
    assert !native || withExtraOutbounds.config.sops.secrets.singbox_extra_outbounds.mode == "0400";
    assert
      !native
      ||
        lib.all
          (
            service:
            builtins.elem
              "extra-outbounds.yaml:${withExtraOutbounds.config.sops.secrets.singbox_extra_outbounds.path}"
              withExtraOutbounds.config.systemd.services.${service}.serviceConfig.LoadCredential
          )
          [
            "sing-box"
            "sing-box-subscription"
          ];
    assert !native || cfg.sops.secrets.singbox_service_policy.key == "singbox_policy";
    assert !native || cfg.sops.secrets.singbox_service_policy.mode == "0400";
    assert
      !native
      ||
        lib.all
          (
            service:
            builtins.elem "private-policy.yaml:${cfg.sops.secrets.singbox_service_policy.path}"
              cfg.systemd.services.${service}.serviceConfig.LoadCredential
          )
          [
            "sing-box"
            "sing-box-subscription"
          ];
    assert !native || lib.all (a: a.assertion) localRules.config.assertions;
    assert !native || lib.any (a: !a.assertion) unknownRules.config.assertions;
    assert
      cfg.dot.networking.proxy.profile.tailnet.hostname == (
        if hostname != null then hostname else "proxy-fixture-${if native then "singbox" else "mihomo"}"
      );
    assert cfg.services.resolved.settings.Resolve.DNS == [ "127.0.0.1:21053" ];
    assert
      cfg.services.resolved.settings.Resolve.Domains == [
        "~."
        "fixture.ts.net"
      ];
    assert cfg.services.sing-box.enable == native;
    assert cfg.services.mihomo.enable == !native;
    assert !native || cfg.systemd.timers.sing-box-subscription.wantedBy == [ ];
    assert !(cfg.systemd.services ? sing-box-tailnet-ssh-replies);
    assert !(cfg.systemd.services ? sing-box-tailnet-routing);
    assert !(cfg.systemd.services ? mihomo-tailnet-routing);
    assert
      if webUI then
        cfg.systemd.services.${webUIService}.wantedBy == [ ]
        && builtins.elem "${backend}.service" cfg.systemd.services.${webUIService}.after
        && cfg.systemd.services.${webUIService}.requires == [ "tailscaled.service" ]
        && cfg.systemd.services.${webUIService}.partOf == [ "tailscaled.service" ]
        &&
          cfg.systemd.services.${webUIService}.serviceConfig.ExecStartPre == [
            "${lib.getExe cfg.services.tailscale.package} wait --timeout=90s"
          ]
        && cfg.systemd.services.${webUIService}.serviceConfig.TimeoutStartSec == "120s"
        && cfg.systemd.services.${webUIService}.serviceConfig.Restart == "on-failure"
        && cfg.systemd.services.${webUIService}.serviceConfig.RestartSec == "30s"
        && lib.hasInfix "--https=2443" cfg.systemd.services.${webUIService}.serviceConfig.ExecStart
        &&
          lib.hasInfix "http://127.0.0.1:29090"
            cfg.systemd.services.${webUIService}.serviceConfig.ExecStart
        && lib.hasInfix "--https=2443" cfg.systemd.services.${webUIService}.serviceConfig.ExecStop
      else
        !(builtins.hasAttr webUIService cfg.systemd.services);
    assert
      !(builtins.hasAttr "${if native then "mihomo" else "sing-box"}-tailnet-webui" cfg.systemd.services);
    assert
      native
      || (
        lib.hasInfix cfg.sops.placeholder.mihomo_subscription_url
          cfg.sops.templates."proxy-mihomo.yaml".content
        &&
          lib.hasInfix cfg.sops.placeholder.mihomo_controller_secret
            cfg.sops.templates."proxy-mihomo.yaml".content
        && !(lib.hasInfix "__SUBSCRIPTION_URL__" cfg.sops.templates."proxy-mihomo.yaml".content)
        && !(lib.hasInfix "__CONTROLLER_SECRET__" cfg.sops.templates."proxy-mihomo.yaml".content)
      );
    assert builtins.all (entry: entry.assertion) cfg.assertions;
    assert builtins.any (
      entry:
      !entry.assertion
      && entry.message == "The shared proxy profile requires distinct mixed, DNS and controller ports."
    ) conflictingPorts.config.assertions;
    true;
}
