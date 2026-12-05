{ lib, ... }:
let
  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.options) mkEnableOption mkOption mkPackageOption;
  inherit (lib.types)
    bool
    enum
    port
    str
    ;

  /*
    Declare the standard enable/package pair, then recursively overlay caller options.

    # Arguments
    - [pkgs, name] Package set and package attribute name.
    - [extraConfig] Additional or overriding option declarations.

    # Type
    `mkProgram :: Pkgs -> String -> AttrSet -> OptionDeclarations`

    # Example
    ```nix
    options.dot.gui.wine = mkProgram pkgs "wine" { };
    ```
  */
  mkProgram =
    pkgs: name: extraConfig:
    recursiveUpdate {
      enable = mkEnableOption "Enable ${name}";
      package = mkPackageOption pkgs name { };
    } extraConfig;

  /*
    Probe a service once a minute. HTTP responses below 500 count as healthy.

    # Arguments
    - [name, service] Endpoint label and the service's scheme, host and port.

    # Type
    `mkGatusEndpoint :: String -> AttrSet -> AttrSet`

    # Example
    ```nix
    (mkGatusEndpoint "demo" { scheme = "http"; host = "localhost"; port = 80; }).url
    => "http://localhost:80"
    ```
  */
  mkGatusEndpoint = name: service: {
    inherit name;
    url = "${service.scheme}://${service.host}:${toString service.port}";
    interval = "1m";
    conditions = [ "[STATUS] < 500" ];
  };

  /*
    Declare service options shared by the backend, reverse proxy and local DNS.

    # Arguments
    - [config, name, defaultPort] System config, service key and listening port.
    - [displayName, subdomain, defaultEnable, scheme] Optional defaults;
      enable follows the selfhosted profile unless overridden.

    # Type
    `mkSelfhostedServiceOptions :: AttrSet -> OptionDeclarations`

    # Example
    ```nix
    options.dot.selfhosted.services.demo = mkSelfhostedServiceOptions {
      inherit config; name = "demo"; defaultPort = 8080;
    };
    ```
  */
  mkSelfhostedServiceOptions =
    {
      config,
      name,
      defaultPort,
      displayName ? name,
      subdomain ? displayName,
      defaultEnable ? config.dot.profiles.selfhosted.enable,
      scheme ? "http",
    }:
    let
      cfg = config.dot.selfhosted.services.${name};
    in
    {
      enable = mkEnableOption displayName // {
        default = defaultEnable;
      };
      host = mkOption {
        type = str;
        default = "127.0.0.1";
        description = "Address ${displayName} listens on.";
      };
      port = mkOption {
        type = port;
        default = defaultPort;
        description = "Port ${displayName} listens on.";
      };
      subdomain = mkOption {
        type = str;
        default = subdomain;
        description = "Local subdomain used by the reverse proxy.";
      };
      scheme = mkOption {
        type = enum [
          "http"
          "https"
        ];
        default = scheme;
        description = "Scheme used by the reverse proxy to reach ${displayName}.";
      };
      hostName = mkOption {
        type = str;
        default = "${cfg.subdomain}.${config.dot.selfhosted.domain}";
        description = "Local host name used by the reverse proxy.";
      };
      localHostAlias = mkOption {
        type = bool;
        default = true;
        description = "Whether this service host name is mapped to localhost on the host machine.";
      };
    };

  /*
    Package the root-only exporter for selected service data and logical DB
    dumps. The command checks the compressed archive before replacing its output.

    # Arguments
    - [pkgs, config] Linux package set and host configuration supplying the runtime tools and export paths.

    # Type
    `mkSelfhostedExportPackage :: Pkgs -> AttrSet -> Package`

    # Example
    ```nix
    lib.getExe (mkSelfhostedExportPackage pkgs config)
    => "…/bin/selfhosted-export"
    ```
  */
  mkSelfhostedExportPackage =
    pkgs: config:
    pkgs.writeShellApplication {
      name = "selfhosted-export";
      runtimeInputs = with pkgs; [
        coreutils
        gnugrep
        gnutar
        config.services.postgresql.package
        systemd
        util-linux
        zstd
      ];
      runtimeEnv.SELFHOSTED_PORTABLE_PATHS = pkgs.writeText "selfhosted-portable-paths" (
        lib.concatLines (map (lib.removePrefix "/") config.dot.selfhosted.backups.portablePaths)
      );
      text = builtins.readFile ../scripts/selfhosted-export.sh;
    };

  /*
    Package the sender for an existing export and PostgreSQL dump. Building
    the package does not send anything; the command must run as root.

    # Arguments
    - [pkgs, config] Package set and host config with backup paths and Taildrop target.

    # Type
    `mkSelfhostedTaildropPackage :: Pkgs -> AttrSet -> Package`

    # Example
    ```nix
    lib.getExe (mkSelfhostedTaildropPackage pkgs config)
    => "…/bin/selfhosted-taildrop-backup"
    ```
  */
  mkSelfhostedTaildropPackage =
    pkgs: config:
    let
      inherit (config.dot.selfhosted) backups;
    in
    pkgs.writeShellApplication {
      name = "selfhosted-taildrop-backup";
      runtimeInputs = with pkgs; [
        coreutils
        tailscale
      ];
      runtimeEnv = {
        SELFHOSTED_EXPORT_DIR = backups.exportDir;
        SELFHOSTED_POSTGRESQL_DUMP = backups.postgresqlDumpFile;
        SELFHOSTED_TAILDROP_TARGET = backups.taildrop.target;
        SELFHOSTED_HOST_NAME = config.networking.hostName;
      };
      text = builtins.readFile ../scripts/selfhosted-taildrop-backup.sh;
    };
in
{
  inherit
    mkProgram
    mkGatusEndpoint
    mkSelfhostedExportPackage
    mkSelfhostedServiceOptions
    mkSelfhostedTaildropPackage
    ;
}
