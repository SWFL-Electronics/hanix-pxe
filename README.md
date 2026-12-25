# HaNix PXE

This independent application flake provides a scheduler-managed iPXE HTTP
endpoint and dnsmasq TFTP service. DHCP defaults off and requires an explicit
interface before it can be enabled. Both units have no boot target; the HaNix
scheduler owns their lifecycle.

The app module is enabled through
`services.hanix.hanixapp.pxe.enabled`. It does not install or alter bootloader,
host storage, or node provisioning configuration.

Run `nix flake check` to evaluate the module, Python server and systemd
lifecycle.
