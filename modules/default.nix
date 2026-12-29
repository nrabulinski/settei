{
  config,
  inputs,
}:
let
  perInput = system: flake: {
    packages = flake.packages.${system};
  };

  lix-eval = import (inputs.lix + "/release.nix") {
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
    inherit (inputs) nixpkgs;
    lixSrc = inputs.lix;
  };
in
{
  config.homeModules = rec {
    settei = ./home;
    default = settei;
  };

  config.nixosModules = rec {
    settei = import ./system {
      inherit perInput;
      isLinux = true;
    };
    combined = {
      imports = [
        settei
        inputs.agenix.nixosModules.age
        inputs.disko.nixosModules.disko
        inputs.mailserver.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        lix-eval.nixosModules.default
        "${inputs.celler}/nixos/cellerd.nix"
        "${inputs.ncro}/nix/module.nix"
        "${inputs.nas}/apple-silicon-support"
        {
          # TODO: Will be necessary once cellerd module is contributed to nixpkgs
          # disabledModules = [
          #   "services/networking/cellerd.nix"
          # ];
          services.cellerd.useFlakeCompatOverlay = false;

          nixpkgs.overlays = [
            (final: _: {
              celler = config.packages.celler.result.${final.stdenv.hostPlatform.system};
            })
          ];
        }
        # TODO: Remove once n-a-s makes .enable default to false
        ({ lib, ... }: {
          hardware.asahi.enable = lib.mkDefault false;
        })
      ];
    };
    default = combined;
  };

  config.darwinModules = rec {
    settei = import ./system {
      inherit perInput;
      isLinux = false;
    };
    combined = {
      imports = [
        settei
        inputs.agenix.darwinModules.age
        inputs.home-manager.darwinModules.home-manager
        lix-eval.darwinModules.default
        "${inputs.ncro}/nix/darwin-module.nix"
      ];
    };
    default = combined;
  };
}
