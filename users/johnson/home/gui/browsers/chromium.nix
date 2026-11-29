{
  pkgs,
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
  inherit (lib.dot) uwsmAppArgs;
  cfg = config.my.gui.apps.chromium;
  enable = osConfig.dot.profiles.graphical.enable && cfg.enable;

  features = en: features: "--${en}-features=" + (concatMapStrings (x: x + ",") features);

  withVaapiDriver =
    driver: override: args:
    let
      package = override args;
    in
    if driver == null then
      package
    else
      pkgs.symlinkJoin {
        name = "${package.name}-${driver}";
        inherit (package) meta version;
        paths = [ package ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/chromium" \
            --set LIBVA_DRIVER_NAME ${lib.escapeShellArg driver}
          ln -sf chromium "$out/bin/chromium-browser"
        '';
      };

  extension =
    {
      id,
      version,
      hash,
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

      extensions = map extension [
        # OneTab
        {
          id = "chphlpgkkbolifaimnlloiipkdnihall";
          version = "2.24";
          hash = "sha256-e9tguLeVyjXBAgZFFDrrjbCLdaAVa5WOzwDDXftOVVE=";
        }

        # Obsidian Web Clipper
        {
          id = "cnjifjpddelmedmihgijeibhnjfabmlf";
          version = "1.8.5";
          hash = "sha256-B85u34Mb8m4Q+hM3hotCaAswI6TRVJICyhSqttv3Dnk=";
        }

        # LuLu Translate
        {
          id = "djbfechcnkppbknmlhfcaoifgnicolin";
          version = "26.10.1";
          hash = "sha256-G4Zz/0ZjMsyREh2d15pEpEPlHt70KVlq7ipRbKSz8R4=";
        }

        # Dark Reader
        {
          id = "eimadpbcbfnmbkopoojfekhnkhdbieeh";
          version = "4.9.135";
          hash = "sha256-C3hXrpL9Ouq0KSu3VaoPEI3mtovBLxjQyH/nV83UCp0=";
        }

        # Vimium C
        {
          id = "hfjbmagddngcpeloejdejnfgbamkjaeg";
          version = "2.13.1";
          hash = "sha256-WtS5sWf7kr6e2uPfsnFTkLzhpHvLNMJwuer5/0SJQWE=";
        }

        # Undo Closed Tabs Button
        {
          id = "ieehkmoiljghfkejgahoheemdjpdinml";
          version = "0.2.4";
          hash = "sha256-AEdtNiDLyhjTC0sFptdwFpiVRD4K03/cf4atcD0BPes=";
        }

        # Vicinae Integration
        {
          id = "kcmipingpfbohfjckomimmahknoddnke";
          version = "1.2.0";
          hash = "sha256-l72iwdFpbAOFkN/fLc5eyLClJwzO8mlBeULvZ++YOgc=";
        }

        # Unhook
        {
          id = "khncfooichmfjbepaaaebmommgaepoid";
          version = "1.6.9";
          hash = "sha256-hiKyaY3/CLquJqjDY49STmbfwSVi5yhpSBn6HvLigCM=";
        }

        # BroTab
        {
          id = "mhpeahbikehnfkfnmopaigggliclhmnc";
          version = "1.4.0";
          hash = "sha256-rgoYW39JbAyER/ilFB2f1ellMTLeS5wVGs4fDv2ccrU=";
        }

        # Video Speed Controller
        {
          id = "nffaoalbilbmmfgbnbgppjihopabppdk";
          version = "0.11.2";
          hash = "sha256-0APkGm69DsnHXrwnuBDspQO5+7JPCWpnu/QfBpGOZW0=";
        }

        # ChatGPT Equation Renderer
        {
          id = "nkkkaendbndanjjndfpebmekhgdjlhkh";
          version = "1.1.2";
          hash = "sha256-kVxQHBr0LQhdk2yPS/+ue2BrHQrxNPTqShL8xSuLjDM=";
        }

        # Linkwarden
        {
          id = "pnidmkljnhbjfffciajlcpeldoljnidn";
          version = "1.5.7";
          hash = "sha256-N42c7VmxVW9qxkgB3MXR8PL6kJoTxPOwFv+hueHDkTw=";
        }

        # uBlock Origin
        {
          id = "cjpalhdlnbpafiamejdnhcphjbkeiagm";
          version = "1.73.0";
          hash = "sha256-am9BiDyrsTDQCNXazBGIKEkMJwE3ZbNRiSR+i+oXg5E=";
        }

        # stylus
        {
          id = "clngdbkpkpeebahjckkjfobafhncgmne";
          version = "2.4.18";
          hash = "sha256-pBaQtsVl4Buy+gQMYNVMtXYxP+nkWcTTjkHnRwnOjeo=";
        }

        # Bitwarden
        {
          id = "nngceckbapebfimnlniiiahkandclblb";
          version = "2026.11.0";
          hash = "sha256-W7/EQcarOCqGd7EzrqP8P/K67XzP5usbFhcbQpiTc/I=";
        }

        # at://wormhole
        {
          id = "aihndpeeoneojofmliffjknbegmipbim";
          version = "1.1.0";
          hash = "sha256-oR4q4U1R5GDjCkwwjZSMU0amR91+T1h76cpsjOxnGiM=";
        }

        # SponsorBlock
        {
          id = "mnjggcdmjocbbbhaepdhchncahnbgone";
          version = "6.1.6";
          hash = "sha256-VYf+K2qZRhAcoN3nxu/nanVcXuW21uY9/EjH9zbNtP8=";
        }

        # Volume Master
        {
          id = "jghecgabfgfdldnmbfkhmffcabddioke";
          version = "2.4.0";
          hash = "sha256-dSLS7Km/5gbb07xEYACAOs9EBfvbJGlqx4qwFkKV95U=";
        }

        # scriptcat
        {
          id = "ndcooeababalnlpkfedmmbbbgkljhpjf";
          version = "1.5.2";
          hash = "sha256-9O1t5Abc5dglgI8OKvDOs1d65mqBHYUIA9eXkAx6Av8=";
        }

        # ff2mpv
        {
          id = "ephjcajbkgplkjmelpglennepbpmdpjg";
          version = "6.0.0";
          hash = "sha256-4VEwf3rqtobbOElIsYi1mIcIvFS3KXlpHYfs3d+AzGg=";
        }

        # Control Panel for Twitter
        {
          id = "kpmjjdhbcfebfjgdnpjagcndoelnidfj";
          version = "4.99.5";
          hash = "sha256-YvLbb2a5lOqh8kw4hj9JUkbzz0haZiajRa5pffBy0fA=";
        }

        # refined github
        {
          id = "hlepfoohegkhhmjieoechaddaejaokhf";
          version = "26.11.6";
          hash = "sha256-02S39HJ5fSmV7DihXwv1U7WxtFTtcerxI15Req/wCpo=";
        }
      ];

      nativeMessagingHosts = [ pkgs.ff2mpv-rust ];

      package = withVaapiDriver cfg.vaapiDriver pkgs.ungoogled-chromium.override {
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
          uwsmAppArgs pkgs (getExe' config.programs.chromium.package "chromium") [ ]
        else
          [ (getExe' config.programs.chromium.package "chromium") ];
    };
  };
}
