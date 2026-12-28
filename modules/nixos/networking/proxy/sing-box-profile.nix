{
  config,
  lib,
  pkgs,
  self,
  ...
}:
let
  cfg = config.dot.networking.proxy;
  inherit (cfg) profile;
  enabled = cfg.enable && profile.enable && cfg.backend == "sing-box";
  inherit (profile) secretsFile;
  python = pkgs.python3.withPackages (p: [ p.pyyaml ]);
  template = builtins.fromJSON (
    builtins.replaceStrings
      (map builtins.toJSON [
        "__TAILNET_DOMAIN__"
        "__TAILNET_HOSTNAME__"
        "__SYSTEM_TAILSCALE_INTERFACE__"
      ])
      (map builtins.toJSON [
        profile.tailnet.domain
        profile.tailnet.hostname
        config.services.tailscale.interfaceName
      ])
      (builtins.readFile profile.singBox.template)
  );
  base = pkgs.writeText "sing-box-base.json" (
    builtins.toJSON (
      lib.recursiveUpdate template {
        experimental.clash_api = {
          external_ui = "${pkgs.metacubexd}";
          external_controller = "127.0.0.1:${toString profile.ports.controller}";
        };
        route.rule_set = map (
          rule:
          if builtins.hasAttr rule.tag profile.singBox.ruleSetFiles then
            {
              inherit (rule) tag format;
              type = "local";
              path = profile.singBox.ruleSetFiles.${rule.tag};
            }
          else
            rule
        ) (template.route.rule_set or [ ]);
        inbounds = map (
          inbound:
          inbound
          // lib.optionalAttrs (inbound.tag == "mixed-in") { listen_port = profile.ports.mixed; }
          // lib.optionalAttrs (inbound.tag == "dns-in") { listen_port = profile.ports.dns; }
        ) template.inbounds;
      }
    )
  );
  subscription = pkgs.writeShellApplication {
    name = "sing-box-subscription";
    runtimeInputs = [
      pkgs.curl
      pkgs.iproute2
    ];
    text = ''
      exec ${lib.getExe python} ${self}/scripts/sing-box-subscription.py "$@" \
        --base ${base} \
        --policy ${profile.singBox.policy} \
        ${lib.optionalString profile.singBox.ipv4OnlyUplink "--ipv4-only-uplink"} \
        --private-policy "$CREDENTIALS_DIRECTORY/private-policy.yaml" \
        ${lib.optionalString profile.singBox.extraOutbounds.enable ''--extra-outbounds "$CREDENTIALS_DIRECTORY/extra-outbounds.yaml"''} \
        --converter ${lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.sub2singbox} \
        --state "$STATE_DIRECTORY" \
        --credentials "$CREDENTIALS_DIRECTORY" \
        --output /run/sing-box/config.json \
        --core ${lib.getExe config.services.sing-box.package}
    '';
  };
  credentials = [
    "nodes.yaml:${config.sops.secrets.singbox_subscription_nodes.path}"
    "controller-secret:${config.sops.secrets.singbox_controller_secret.path}"
    "subscription-url:${config.sops.secrets.singbox_subscription_url.path}"
    "private-policy.yaml:${config.sops.secrets.singbox_service_policy.path}"
  ]
  ++ lib.optionals profile.singBox.extraOutbounds.enable [
    "extra-outbounds.yaml:${config.sops.secrets.singbox_extra_outbounds.path}"
  ];
in
{
  config = lib.mkIf enabled {
    dot.networking.proxy.singBox.configFile = "/run/sing-box/config.json";
    sops.secrets = {
      singbox_subscription_nodes = {
        sopsFile = secretsFile;
        key = "subscription_nodes";
        restartUnits = [ "sing-box.service" ];
      };
      singbox_controller_secret = {
        sopsFile = secretsFile;
        key = "controller_secret";
        restartUnits = [ "sing-box.service" ];
      };
      singbox_service_policy = {
        sopsFile = secretsFile;
        key = "singbox_policy";
        restartUnits = [ "sing-box.service" ];
      };
      singbox_subscription_url = {
        sopsFile = secretsFile;
        key = "subscription_url";
      };
    }
    // lib.optionalAttrs profile.singBox.extraOutbounds.enable {
      singbox_extra_outbounds = {
        sopsFile = secretsFile;
        key = "extra_outbounds";
        restartUnits = [ "sing-box.service" ];
      };
    };

    systemd.services.sing-box = {
      # The upstream oneshot is not otherwise rerun when only its flags change on switch.
      after = [ "tailscaled-set.service" ];
      requires = [ "tailscaled-set.service" ];
      serviceConfig = {
        LoadCredential = credentials;
        ExecStartPre = [ "${lib.getExe subscription} generate" ];
        UMask = "0077";
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };
    systemd.services.sing-box-subscription = {
      description = "Refresh sing-box nodes directly, keeping the last valid subscription on failure";
      after = [
        "network-online.target"
        "sops-install-secrets.service"
      ];
      wants = [ "network-online.target" ];
      requires = [ "sops-install-secrets.service" ];
      serviceConfig = {
        Type = "oneshot";
        User = "sing-box";
        Group = "sing-box";
        StateDirectory = "sing-box";
        StateDirectoryMode = "0700";
        LoadCredential = credentials;
        ExecStart = "${lib.getExe subscription} update";
        ExecStartPost = "+${pkgs.systemd}/bin/systemctl try-restart sing-box.service";
        UMask = "0077";
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
        CapabilityBoundingSet = [ "CAP_NET_RAW" ];
        AmbientCapabilities = [ "CAP_NET_RAW" ];
      };
    };
    systemd.timers.sing-box-subscription = {
      wantedBy = lib.optionals cfg.autoStart [ "timers.target" ];
      timerConfig = {
        OnBootSec = "15m";
        OnUnitActiveSec = "1d";
        RandomizedDelaySec = "5m";
      };
    };

    assertions = [
      {
        assertion = lib.all (
          tag:
          lib.any (rule: rule.tag == tag && rule.type == "remote" && rule ? format) (
            template.route.rule_set or [ ]
          )
        ) (builtins.attrNames profile.singBox.ruleSetFiles);
        message = "singBox.ruleSetFiles must reference remote template rule sets with an explicit format.";
      }
      {
        assertion = !config.services.mihomo.enable;
        message = "Do not run sing-box and Mihomo TUN/controller simultaneously.";
      }
    ];
  };
}
