# SPDX-License-Identifier: MIT

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.labdiscoveryengine;

  commonEnvironment = {
    FLASK_CONFIG = "production";
    LABDISCOVERYENGINE_DIRECTORY = cfg.configurationDirectory;
    REDIS_URL = "redis://127.0.0.1:${toString cfg.redisPort}/0";
  };

  commonServiceConfig = {
    User = cfg.user;
    Group = cfg.group;
    WorkingDirectory = cfg.stateDirectory;
    Restart = "on-failure";
    RestartSec = "2s";
    NoNewPrivileges = true;
    PrivateTmp = true;
    ProtectHome = true;
    ProtectSystem = "strict";
    ReadWritePaths = [ cfg.stateDirectory ];
  }
  // lib.optionalAttrs (cfg.environmentFile != null) {
    EnvironmentFile = cfg.environmentFile;
  };
in
{
  options.services.labdiscoveryengine = {
    enable = lib.mkEnableOption "LabDiscoveryEngine";

    package = lib.mkPackageOption pkgs "labdiscoveryengine" { };

    user = lib.mkOption {
      type = lib.types.str;
      default = "labdiscoveryengine";
      description = "User account under which the web and worker services run.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "labdiscoveryengine";
      description = "Group under which the web and worker services run.";
    };

    configurationDirectory = lib.mkOption {
      type = lib.types.path;
      default = "/etc/labdiscoveryengine";
      description = ''
        Directory containing configuration.yml, resources.yml,
        laboratories.yml, and credentials.yml.
      '';
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Optional systemd environment file for secrets.";
    };

    stateDirectory = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/labdiscoveryengine";
      description = "Writable working and state directory.";
    };

    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address on which Gunicorn listens.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "TCP port on which Gunicorn listens.";
    };

    redisPort = lib.mkOption {
      type = lib.types.port;
      default = 6379;
      description = "Local Redis port used by LDE scheduling.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.configurationDirectory != cfg.stateDirectory;
        message = "LDE configurationDirectory and stateDirectory must differ.";
      }
    ];

    users.groups.${cfg.group} = { };
    users.users.${cfg.user} = {
      isSystemUser = true;
      inherit (cfg) group;
      home = cfg.stateDirectory;
    };

    services.redis.servers.labdiscoveryengine = {
      enable = true;
      bind = "127.0.0.1";
      port = cfg.redisPort;
    };

    systemd = {
      tmpfiles.rules = [
        "d ${cfg.stateDirectory} 0750 ${cfg.user} ${cfg.group} - -"
      ];

      services.labdiscoveryengine-web = {
        description = "LabDiscoveryEngine web service";
        wantedBy = [ "multi-user.target" ];
        after = [
          "network.target"
          "redis-labdiscoveryengine.service"
        ];
        requires = [ "redis-labdiscoveryengine.service" ];
        environment = commonEnvironment;
        serviceConfig = commonServiceConfig // {
          ExecStart = lib.escapeShellArgs [
            "${cfg.package}/bin/labdiscoveryengine-web"
            "--bind"
            "${cfg.listenAddress}:${toString cfg.port}"
            "--workers"
            "2"
            "labdiscoveryengine:create_app('production')"
          ];
        };
      };

      services.labdiscoveryengine-worker = {
        description = "LabDiscoveryEngine asynchronous worker";
        wantedBy = [ "multi-user.target" ];
        after = [
          "network.target"
          "redis-labdiscoveryengine.service"
        ];
        requires = [ "redis-labdiscoveryengine.service" ];
        environment = commonEnvironment;
        serviceConfig = commonServiceConfig // {
          ExecStart = lib.escapeShellArgs [
            "${cfg.package}/bin/lde"
            "worker"
            "run"
          ];
        };
      };
    };
  };
}
