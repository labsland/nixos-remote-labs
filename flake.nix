# SPDX-License-Identifier: MIT

{
  description = "Reproducible NixOS infrastructure for remote laboratories";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      supportedSystems = [
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        rec {
          labdiscoveryengine = pkgs.callPackage ./nix/package.nix { };
          default = labdiscoveryengine;
        }
      );

      nixosModules = rec {
        labdiscoveryengine = import ./nix/module.nix;
        default = labdiscoveryengine;
      };

      checks = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          package = self.packages.${system}.labdiscoveryengine;
          module-evaluation =
            let
              evaluated = nixpkgs.lib.nixosSystem {
                inherit system;
                modules = [
                  self.nixosModules.labdiscoveryengine
                  {
                    services.labdiscoveryengine = {
                      enable = true;
                      package = self.packages.${system}.labdiscoveryengine;
                    };
                    system.stateVersion = "26.05";
                  }
                ];
              };
            in
            pkgs.writeText "labdiscoveryengine-module-evaluation" (
              builtins.toJSON {
                options = builtins.attrNames evaluated.options.services.labdiscoveryengine;
                webExecStart = evaluated.config.systemd.services.labdiscoveryengine-web.serviceConfig.ExecStart;
                workerExecStart =
                  evaluated.config.systemd.services.labdiscoveryengine-worker.serviceConfig.ExecStart;
              }
            );
          service = pkgs.callPackage ./nix/service-test.nix {
            inherit (self) nixosModules;
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.nixfmt
              pkgs.statix
            ];
          };
        }
      );
    };
}
