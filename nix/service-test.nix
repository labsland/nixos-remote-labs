# SPDX-License-Identifier: MIT

{
  nixosModules,
  testers,
  ...
}:

testers.runNixOSTest {
  name = "labdiscoveryengine-service";

  nodes.machine =
    { pkgs, ... }:
    {
      imports = [ nixosModules.labdiscoveryengine ];

      services.labdiscoveryengine = {
        enable = true;
        package = pkgs.callPackage ./package.nix { };
        listenAddress = "127.0.0.1";
        port = 8080;
        stateDirectory = "/var/lib/lde-test-state";
      };

      environment = {
        etc = {
          "labdiscoveryengine/configuration.yml".text = ''
            SECRET_KEY: nixos-test-secret
            DEFAULT_LAB_VISIBILITY: public
            INSTITUTION_NAME: NixOS test institution
          '';
          "labdiscoveryengine/resources.yml".text = "{}";
          "labdiscoveryengine/laboratories.yml".text = "{}";
          "labdiscoveryengine/credentials.yml".text = ''
            administrators: {}
            external: {}
          '';
        };
        systemPackages = [ pkgs.curl ];
      };

      system.stateVersion = "26.05";
    };

  testScript = ''
    start_all()
    machine.wait_for_unit("redis-labdiscoveryengine.service")
    machine.wait_for_unit("labdiscoveryengine-web.service")
    machine.wait_for_unit("labdiscoveryengine-worker.service")
    machine.wait_for_open_port(8080)
    machine.succeed("curl --max-time 30 --fail --silent --show-error http://127.0.0.1:8080/ > /tmp/lde-index.html")
    machine.succeed("test -s /tmp/lde-index.html")
    machine.succeed(
        "asset=$(grep -oE '/static/gen/[^\" ]+\\.css' /tmp/lde-index.html | head -n1); "
        "test -n \"$asset\"; "
        "curl --max-time 30 --fail --silent --show-error "
        "\"http://127.0.0.1:8080$asset\" > /tmp/lde-asset.css; "
        "test -s /tmp/lde-asset.css"
    )
    machine.succeed(
        "curl --max-time 30 --fail --silent --show-error "
        "http://127.0.0.1:8080/static/gen/fontawesome/webfonts/fa-solid-900.woff2 "
        "> /tmp/fa-solid-900.woff2; test -s /tmp/fa-solid-900.woff2"
    )
    machine.succeed("test \"$(stat -c '%U:%G:%a' /var/lib/lde-test-state)\" = 'labdiscoveryengine:labdiscoveryengine:750'")
    machine.succeed("systemctl show -p User --value labdiscoveryengine-web.service | grep -Fx labdiscoveryengine")
    machine.succeed("systemctl show -p User --value labdiscoveryengine-worker.service | grep -Fx labdiscoveryengine")
    machine.succeed("systemctl is-active --quiet labdiscoveryengine-web.service")
    machine.succeed("systemctl is-active --quiet labdiscoveryengine-worker.service")
  '';
}
