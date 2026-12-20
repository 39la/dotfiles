let
  env = import ../../lib/env.nix;
  domain = env "DOTFILES_DOMAIN" "saqu.la";
  tailnet = env "DOTFILES_TAILNET" "example-tailnet.ts.net";
  ociTailscaleHost = env "DOTFILES_OCI_TAILSCALE_HOST" "oci-arm";
  torContactInfo = "tor[]${domain}";
  globalpingSubnet = env "DOTFILES_OCI_GLOBALPING_SUBNET" "172.25.0.0/24";
  warriorSubnet = env "DOTFILES_OCI_WARRIOR_SUBNET" "172.26.0.0/24";
  minecraftSubnet = env "DOTFILES_OCI_MINECRAFT_SUBNET" "172.27.0.0/16";
in
{
  hostname = "oci-nixcloud";
  deployHost = "${ociTailscaleHost}.${tailnet}";
  username = env "DOTFILES_USERNAME" "example";
  locale = "en_US.UTF-8";
  timezone = "Asia/Tokyo";

  # Disk 設定
  disks = {
    # block storage を有効にする (/dev/sdb -> /data)
    # まだ block storage が接続されていない場合は false にする
    blockStorage = {
      enable = true; # OCI で block storage が接続されたら true にする
      device = "/dev/sdb";
      mountpoint = "/data";
      # block volume 上の保存先
      paths = {
        docker = "/data/docker";
        containerd = "/data/containerd";
        podman = "/data/podman";
        k3s = "/data/k3s";
        apps = "/data/apps";
        backups = "/data/backups";
      };
    };
  };

  # Tailscale ネットワーク設定
  networking = {
    subnets = [
      (env "DOTFILES_OCI_TAILSCALE_SUBNET" "10.42.0.0/24")
      "169.254.169.254/32"
    ];
    dockerSubnets = {
      hermes = env "DOTFILES_OCI_HERMES_SUBNET" "172.24.0.0/24";
      globalping = globalpingSubnet;
      warrior = warriorSubnet;
      minecraft = minecraftSubnet;
    };
    acceptRoutes = true;
    advertiseExitNode = false;
    hostname = "oci-nixcloud";
  };

  # Tor relay / WebTunnel bridge 用 IP。
  # 実値は `.env` の DOTFILES_OCI_TOR_* / DOTFILES_* から読み込む。
  tor = {
    relay = {
      privateIp = env "DOTFILES_OCI_TOR_RELAY_PRIVATE_IP" "10.42.0.119";
      publicIp = env "DOTFILES_OCI_TOR_RELAY_PUBLIC_IP" "203.0.113.5";
      nickname = env "DOTFILES_TOR_RELAY_NICKNAME" "ExampleRelay";
      contactInfo = torContactInfo;
    };
    bridge = {
      privateIp = env "DOTFILES_OCI_TOR_BRIDGE_PRIVATE_IP" "10.42.0.94";
      publicIp = env "DOTFILES_OCI_TOR_BRIDGE_PUBLIC_IP" "203.0.113.9";
      domain = "bridge.${domain}";
      acmeEmail = env "DOTFILES_EMAIL" "ping@example.com";
      contactInfo = torContactInfo;
      nickname = env "DOTFILES_OCI_TOR_BRIDGE_NICKNAME" "ExampleBridge";
    };
  };

  # Globalping probe 用 IP。
  globalping = {
    privateIp = env "DOTFILES_OCI_GLOBALPING_PRIVATE_IP" "10.42.0.101";
    publicIp = env "DOTFILES_OCI_GLOBALPING_PUBLIC_IP" "203.0.113.17";
  };

  # egress VNIC (Phase 4 Step 1) 用。
  egress = {
    interface = "enp2s0";
    address = env "DOTFILES_OCI_EGRESS_PRIVATE_IP" "10.42.0.198";
    prefixLength = 24;
    subnet = env "DOTFILES_OCI_EGRESS_SUBNET" "10.42.0.0/24";
    gateway = env "DOTFILES_OCI_EGRESS_GATEWAY" "10.42.0.1";
    table = 1002;
    # SNAT されて egress VNIC のアドレスで出ていく docker 網。転送
    # パケットの経路決定は SNAT 前の送信元で決まるため、これらの
    # subnet 自体にも egress table への rule が要る。
    forwardSubnets = [
      globalpingSubnet # globalping-probe -> globalping IP へ SNAT
      warriorSubnet # archiveteam-warrior -> pool #1 へ SNAT
    ];
  };

  # public VNIC (Phase 4 Step 2) 用。Tor と Minecraft をここに載せる。
  public = {
    interface = "enp3s0";
    address = env "DOTFILES_OCI_PUBLIC_PRIVATE_IP" "10.42.0.7";
    prefixLength = 24;
    subnet = env "DOTFILES_OCI_PUBLIC_SUBNET" "10.42.0.0/24";
    gateway = env "DOTFILES_OCI_PUBLIC_GATEWAY" "10.42.0.1";
    table = 1003;
    forwardSubnets = [
      minecraftSubnet # minecraft (router / pack-host) -> public primary へ reverse NAT
    ];
  };

  # lab VNIC (Phase 4 第1歩) 用。
  # アドレス未設定の間は lab.nix が何も構成しない。
  lab = {
    interface = "enp1s0";
    address = env "DOTFILES_OCI_LAB_PRIVATE_IP" "10.42.1.61";
    prefixLength = 24;
    subnet = env "DOTFILES_OCI_LAB_SUBNET" "10.42.1.0/24";
    gateway = env "DOTFILES_OCI_LAB_GATEWAY" "10.42.1.1";
    vcnCidr = env "DOTFILES_OCI_VCN_CIDR" "10.42.0.0/16";
    table = 1001;
  };

  # egress proxy が tailnet からの接続を許可するクライアント IP。
  egressProxy = {
    allowedTailscaleIp = env "DOTFILES_OCI_EGRESS_PROXY_TAILSCALE_IP" "100.64.0.10";
  };
}
