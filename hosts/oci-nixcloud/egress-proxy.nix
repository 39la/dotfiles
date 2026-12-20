{
  hostVars,
  lib,
  pkgs,
  ...
}:
let
  pool = builtins.fromJSON (builtins.readFile ./crawler-egress.json);
  containerSubnet = hostVars.networking.dockerSubnets.hermes;
  # ACL: macbook (tailnet) / hermes net / host-local (loopback) only, dest 80,443 only.
  # host-local was previously denied, which forced host crawlers to source-bind
  # around 3proxy; loopback is now allowed explicitly.
  # Listen stays -i0.0.0.0: 3proxy takes a single internal address per service,
  # while 18001-18020 must serve both tailnet and loopback and 19001-19020 the
  # docker gateway. Reachability is instead restricted by the NixOS firewall
  # (network.nix / default.nix): proxy ports are not in allowedTCPPorts, and
  # nixos-fw accepts them only from tailscale0, lo, and the hermes subnet (19001s).
  mkProxy = port: external: ''
    allow * 127.0.0.1 * 80,443
    allow * ${hostVars.egressProxy.allowedTailscaleIp} * 80,443
    allow * ${containerSubnet} * 80,443
    deny *
    proxy -i0.0.0.0 -p${toString port} -e${external}
  '';
  services = lib.imap0 (index: entry: [
    (mkProxy (18001 + index) entry.private_ip)
    (mkProxy (19001 + index) entry.private_ip)
  ]) pool;
  config = pkgs.writeText "crawler-3proxy.cfg" ''
    maxconn 64
    auth iponly
    ${lib.concatStringsSep "\n" (lib.flatten services)}
  '';
in
{
  home.file.".local/state/crawler-3proxy/3proxy.cfg".source = config;

  systemd.user.services.crawler-egress-proxy = {
    Unit.Description = "OCI crawler egress proxy";
    Service = {
      ExecStart = "${pkgs._3proxy}/bin/3proxy ${config}";
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
