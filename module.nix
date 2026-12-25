{ config, lib, pkgs, ... }:

let
  settings = config.services.hanix.hanixapp.pxe;
  bootScript = if settings.bootUrl != "" then ''
    #!ipxe
    echo HaNix PXE bootstrap
    dhcp
    chain ${settings.bootUrl} || shell
  '' else ''
    #!ipxe
    echo HaNix PXE bootstrap
    dhcp
    shell
  '';
in {
  options.services.hanix.hanixapp.pxe = {
    package = lib.mkOption {
      type = lib.types.package;
      default = null;
    };
    interface = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Network interface used when optional PXE DHCP is enabled.";
    };
    dhcpEnable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable dnsmasq DHCP alongside PXE and TFTP.";
    };
    bootUrl = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Optional iPXE chainload URL.";
    };
  };

  config = lib.mkIf settings.enabled {
    assertions = [
      {
        assertion = settings.package != null;
        message = "enabled HaNix PXE app requires its pinned package";
      }
      {
        assertion = !settings.dhcpEnable || settings.interface != "";
        message = "PXE DHCP requires an explicit interface";
      }
    ];

    environment.etc."hanix/pxe/http/boot.ipxe".text = bootScript;
    environment.etc."hanix/pxe/tftp".source = pkgs.ipxe;

    services.dnsmasq = {
      enable = true;
      resolveLocalQueries = false;
      settings = {
        port = 0;
        enable-tftp = true;
        tftp-root = "/etc/hanix/pxe/tftp";
        tftp-port-range = "40000,40100";
      } // lib.optionalAttrs settings.dhcpEnable {
        interface = [ settings.interface ];
        bind-interfaces = true;
        log-dhcp = true;
        dhcp-match = [ "set:efi64,option:client-arch,7" ];
        dhcp-boot = [ "tag:efi64,ipxe.efi" "undionly.kpxe" ];
      };
    };

    users.groups.pxe = { };
    users.users.pxe = {
      isSystemUser = true;
      group = "pxe";
    };
    systemd.services.dnsmasq.wantedBy = lib.mkForce [ ];
    systemd.services.hanix-pxe = {
      description = "HaNix PXE boot script server";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = lib.mkForce [ ];
      serviceConfig = {
        ExecStart = "${settings.package}/bin/hanix-pxe --assets /etc/hanix/pxe/http --host 0.0.0.0 --port ${toString settings.port}";
        Group = "pxe";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        Restart = "on-failure";
        RestartSec = "5s";
        User = "pxe";
      };
    };
    networking.firewall.allowedTCPPorts = [ settings.port ];
    networking.firewall.allowedUDPPorts = lib.optionals settings.dhcpEnable [ 67 68 ];
  };
}
