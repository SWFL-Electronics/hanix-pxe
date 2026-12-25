{
  description = "PXE and TFTP service as a scheduler-managed HaNix application";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";

  outputs = { self, nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      package = pkgs.writeShellApplication {
        name = "hanix-pxe";
        runtimeInputs = [ pkgs.python3 ];
        text = ''exec python3 ${./server.py} "$@"'';
      };
    in {
      packages.${system}.default = package;
      nixosModules.default = ./module.nix;
      hanixApps.pxe = {
        schemaVersion = 1;
        appId = "hanix.pxe";
        instanceId = "pxe";
        version = "0.1.0";
        systems = [ system ];
        capabilities = { web = true; sso = false; storage = false; vip = false; };
        module = self.nixosModules.default;
        inherit package;
        units = [ "hanix-pxe.service" "dnsmasq.service" ];
        mainUnit = "hanix-pxe.service";
        port = 8081;
        readiness = "http";
        readinessPath = "/health";
        startupTimeout = 30;
        shutdownTimeout = 15;
        resources = { cpuShares = 50; memoryBytes = 67108864; };
        dependencies = [ ];
        storage = [ ];
      };
      checks.${system}.application = pkgs.runCommand "hanix-pxe-application" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        python3 -m py_compile ${./server.py}
        test -e ${./module.nix}
        test -x ${package}/bin/hanix-pxe
        test -e ${pkgs.ipxe}/ipxe.efi
        test -e ${pkgs.ipxe}/undionly.kpxe
        touch $out
      '';
    };
}
