{ config, lib, ... }:
{
  nix.settings = {
    # given the users in this list the right to specify additional substituters via:
    #    1. `nixConfig.substituers` in `flake.nix`
    #    2. command line args `--options substituers http://xxx`
    # substituers that will be considered before the official ones(https://cache.nixos.org)
    substituters =
      lib.optionals (!(config.dot.profiles.cloud.enable or false)) [
        # cache mirrors located in China, queried before overseas caches on domestic hosts
        "https://mirrors.ustc.edu.cn/nix-channels/store?priority=1"
        "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=2"
      ]
      ++ [
        # public binary cache hosted in Germany (TUM), queried before the official CDN
        # it is an additional cache, not a full cache.nixos.org mirror
        "https://cache.dos.cit.tum.de?priority=5"

        # official nix cache mirror, high priority
        "https://cache.nixos.org?priority=10"
        "https://nix-community.cachix.org"
        "https://fenix.cachix.org"

        "https://yazi.cachix.org"
        "https://nix-gaming.cachix.org"
        "https://cache.numtide.com"
        "https://mst-mkt.cachix.org"
      ];
    trusted-public-keys = [
      "cache.dos.cit.tum.de-1:ZCSRbf/HsV0XwrrfR4dC6HyrjqwqKXmR/hDPsYyZ9Sg="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "fenix.cachix.org-1:ecJhr+RdYEdcVgUkjruiYhjbBloIEGov7bos90cZi0Q="
      "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
      "yazi.cachix.org-1:Dcdz63NZKfvUCbDGngQDAZq6kOroIrFoyO064uvLh8k="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "mst-mkt.cachix.org-1:Ap1WSTd2tPEsFkNutQ7+X8OGtv7kOy9Q+xzvBvcL7FU="
    ];
  };
}
