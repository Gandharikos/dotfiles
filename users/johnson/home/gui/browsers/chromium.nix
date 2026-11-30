{
  pkgs,
  inputs,
  config,
  lib,
  osConfig,
  ...
}:
let
  inherit (lib.options) mkEnableOption mkOption;
  inherit (lib.modules) mkIf;
  inherit (lib.lists) concatLists head;
  inherit (lib.meta) getExe';
  inherit (lib.strings) concatMapStrings enableFeature getVersion;
  inherit (lib.types) nullOr str;
  inherit (lib.versions) splitVersion;
  inherit (lib.dot) withUWSM;
  cfg = config.my.gui.apps.chromium;
  enable = osConfig.dot.profiles.graphical.enable && cfg.enable;

  features = en: features: "--${en}-features=" + (concatMapStrings (x: x + ",") features);

  mkChromium =
    args:
    let
      package = pkgs.ungoogled-chromium.override args;
    in
    if cfg.vaapiDriver == null then
      package
    else
      inputs.nix-wrapper-modules.lib.wrapPackage {
        inherit pkgs package;
        binName = "chromium";
        aliases = [ "chromium-browser" ];
        env.LIBVA_DRIVER_NAME = cfg.vaapiDriver;
      };

  extension =
    {
      id,
      version,
      hash,
      ...
    }:
    {
      inherit id version;
      crxPath = pkgs.fetchurl {
        name = "${id}.crx";
        url = "https://clients2.google.com/service/update2/crx?response=redirect&acceptformat=crx2,crx3&prodversion=${head (splitVersion (getVersion config.programs.chromium.package))}&x=id%3D${id}%26installsource%3Dondemand%26uc";
        inherit hash;
      };
    };
in
{
  options.my.gui.apps.chromium = {
    enable = mkEnableOption "Chromium" // {
      default = config.my.gui.browser.default == "chromium";
    };

    vaapiDriver = mkOption {
      type = nullOr str;
      default = null;
      description = "VA-API driver to use for Chromium video decoding.";
    };
  };

  config = mkIf enable {
    programs.chromium = {
      enable = true;

      extensions = map extension (lib.importJSON ./chromium-extensions.json);

      nativeMessagingHosts = [ pkgs.ff2mpv-rust ];

      package = mkChromium {
        enableWideVine = true;

        # https://github.com/secureblue/hardened-chromium
        # https://github.com/secureblue/secureblue/blob/e500f078efc5748d5033a881bbbcdcd2de95a813/files/system/usr/etc/chromium/chromium.conf.md
        commandLineArgs = concatLists [
          # Aesthetics
          [
            "--gtk-version=4"
            "--vertical-tabs"
          ]

          # Performance
          [
            (enableFeature true "gpu-rasterization")
            (enableFeature true "oop-rasterization")
            (enableFeature true "zero-copy")

            # share a process per site
            "--process-per-site"

            # allow parallel downloads
            (enableFeature true "parallel-downloading")

            # vaapi info: https://chromium.googlesource.com/chromium/src/+/refs/heads/main/docs/gpu/vaapi.md
            "--ignore-gpu-blocklist"
            "--disable-gpu-driver-bug-workaround"
          ]

          # Wayland
          [ "--ozone-platform=wayland" ]

          # Etc
          [
            "--disk-cache=$XDG_RUNTIME_DIR/chromium-cache"

            "--no-first-run"
            "--disable-wake-on-wifi"
            "--disable-breakpad"

            # please stop asking me to be the default browser
            "--no-default-browser-check"

            # hdr some others too
            (enableFeature true "experimental-web-platform-features")

            # I don't need these, thus I disable them
            (enableFeature false "speech-api")
            (enableFeature false "speech-synthesis-api")
          ]

          # Security
          [
            # Disable pings
            "--no-pings"

            # Require HTTPS for component updater
            "--component-updater=require_encryption"

            # Disable crash upload
            "--no-crash-upload"

            # don't run things without asking
            "--no-service-autorun"

            # Disable sync
            "--disable-sync"

            # disable canvas reading for privacy
            # (enableFeature false "reading-from-canvas")

            "--password-store=gnome-libsecret"
          ]

          [
            (features "enable" [
              # needed for wayland
              "UseOzonePlatform"

              "MiddleClickAutoscroll"

              # allow manifest v2
              "AllowLegacyMV2Extensions"

              # see the performance section as to why these are added
              "AcceleratedVideoEncoder"
              "AcceleratedVideoDecodeLinuxGL"
              "WaylandLinuxDrmSyncobj"

              # Enable visited link database partitioning
              "PartitionVisitedLinkDatabase"

              # Enable prefetch privacy changes
              "PrefetchPrivacyChanges"

              # Enable split cache
              "SplitCacheByNetworkIsolationKey"
              "SplitCodeCacheByNetworkIsolationKey"

              # Enable partitioning connections
              "EnableCrossSiteFlagNetworkIsolationKey"
              "HttpCacheKeyingExperimentControlGroup"
              "PartitionConnectionsByNetworkIsolationKey"

              # Enable strict origin isolation
              "StrictOriginIsolation"

              # Enable reduce accept language header
              "ReduceAcceptLanguage"

              # Enable content settings partitioning
              "ContentSettingsPartitioning"
            ])

            (features "disable" [
              # Disable autofill
              "AutofillPaymentCardBenefits"
              "AutofillPaymentCvcStorage"
              "AutofillPaymentCardBenefits"

              # Disable third-party cookie deprecation bypasses
              "TpcdHeuristicsGrants"
              "TpcdMetadataGrants"

              # Disable hyperlink auditing
              "EnableHyperlinkAuditing"

              # Disable showing popular sites
              "NTPPopularSitesBakedInContent"
              "UsePopularSitesSuggestions"

              # Disable article suggestions
              "EnableSnippets"
              "ArticlesListVisible"
              "EnableSnippetsByDse"

              # Disable content feed suggestions
              "InterestFeedV2"

              # Disable media DRM preprovisioning
              "MediaDrmPreprovisioning"

              # Disable autofill server communication
              "AutofillServerCommunication"

              # Disable new privacy sandbox features
              "PrivacySandboxSettings4"
              "BrowsingTopics"
              "BrowsingTopicsDocumentAPI"
              "BrowsingTopicsParameters"

              # Disable translate button
              "AdaptiveButtonInTopToolbarTranslate"

              # Disable detailed language settings
              "DetailedLanguageSettings"

              # Disable fetching optimization guides
              "OptimizationHintsFetching"

              # Partition third-party storage
              "DisableThirdPartyStoragePartitioningDeprecationTrial2"

              # Disable media engagement
              "PreloadMediaEngagementData"
              "MediaEngagementBypassAutoplayPolicies"

              # allow manifest v2
              "ExtensionsManifestV3Only"
              "ExtensionManifestV2Unsupported"
              "ExtensionManifestV2Disabled"
            ])
          ]
        ];
      };
    };

    my.gui.browser = mkIf (config.my.gui.browser.default == "chromium") {
      desktopId = "chromium-browser.desktop";
      command =
        if osConfig.dot.gui.session.uwsm.enable then
          withUWSM pkgs (getExe' config.programs.chromium.package "chromium") [ ]
        else
          [ (getExe' config.programs.chromium.package "chromium") ];
    };
  };
}
