{
  config,
  username,
  lib,
  pkgs,
  ...
}:
{
  age.secrets.cross-seed-config = {
    file = ../../secrets/cross-seed-config.age;
    owner = config.services.cross-seed.user;
  };
  age.secrets.rab-lol-cf = {
    file = ../../secrets/rab-lol-cf.age;
    owner = config.services.nginx.user;
  };

  boot = {
    supportedFilesystems = [ "zfs" ];
    zfs.extraPools = [ "yottapool" ];
    zfs.forceImportRoot = false;
  };

  services.zfs = {
    autoScrub.enable = true;
    zed.settings = {
      ZED_DEBUG_LOG = "/tmp/zed.debug.log";
      ZED_EMAIL_ADDR = [ username ];
      ZED_EMAIL_PROG = lib.getExe pkgs.msmtp;
      ZED_EMAIL_OPTS = "@ADDRESS@";

      ZED_NOTIFY_INTERVAL_SECS = 3600;
      ZED_NOTIFY_VERBOSE = true;

      ZED_USE_ENCLOSURE_LEDS = true;
      ZED_SCRUB_AFTER_RESILVER = true;
    };
  };

  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };

  # TODO: Clean up. Potentially make it a separate module
  services.avahi = {
    nssmdns4 = true;
    enable = true;
    openFirewall = true;
    settings.publish = {
      disable-publishing = false;
      disable-user-service-publishing = false;
      publish-addresses = true;
    };
    extraServiceFiles = {
      timemachine = ''
        <?xml version="1.0" standalone='no'?>
        <!DOCTYPE service-group SYSTEM "avahi-service.dtd">
        <service-group>
          <name replace-wildcards="yes">%h</name>
          <service>
            <type>_smb._tcp</type>
            <port>445</port>
          </service>
            <service>
            <type>_device-info._tcp</type>
            <port>0</port>
            <txt-record>model=TimeCapsule8,119</txt-record>
          </service>
          <service>
            <type>_adisk._tcp</type>
            <txt-record>dk0=adVN=tm_share,adVF=0x82</txt-record>
            <txt-record>sys=waMa=0,adVF=0x100</txt-record>
          </service>
        </service-group>
      '';
    };
  };

  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "hosts allow" = "0.0.0.0/0";
        "guest account" = "nobody";
        "map to guest" = "bad user";
        "getwd cache" = "true";
        "strict sync" = "no";
        "use sendfile" = "true";
      };
      "tm_share" = {
        "path" = "/media/data/tm_share";
        "valid users" = "niko";
        "public" = "no";
        "writeable" = "yes";
        "force user" = "niko";
        "fruit:aapl" = "yes";
        "fruit:time machine" = "yes";
        "vfs objects" = "catia fruit streams_xattr";
      };
    };
  };

  # TODO: Declaratively configure services
  services.jellyfin = {
    enable = true;
    openFirewall = true;
  };
  services.radarr.enable = true;
  services.sonarr.enable = true;
  services.prowlarr.enable = true;
  services.seerr.enable = true;
  services.deluge = {
    enable = true;
    package = pkgs.deluged.overrideAttrs { pname = "deluge"; };
    web.enable = true;
    config.download_location = "/media/deluge";
  };
  services.cross-seed = {
    enable = true;
    user = "deluge";
    group = "deluge";
    settingsFile = config.age.secrets.cross-seed-config.path;
    settings = {
      linkDirs = [ "/media/cross-seed-links" ];
      delay = 60 * 5;
      matchMode = "partial";
      skipRecheck = true;
      maxDataDepth = 2;
      action = "inject";
    };
  };

  users = {
    users = {
      jellyfin.extraGroups = [
        "radarr"
        "sonarr"
      ];
      radarr.extraGroups = [ "deluge" ];
      sonarr.extraGroups = [ "deluge" ];
      ${username}.extraGroups = [ "deluge" ];
    };
  };

  services.nginx.virtualHosts."flix.rab.lol" = {
    forceSSL = true;
    useACMEHost = "_wildcard.rab.lol";
    locations."/" = {
      proxyPass = "http://localhost:8096";
      proxyWebsockets = true;
    };
  };
  services.nginx.virtualHosts."seerr.rab.lol" = {
    forceSSL = true;
    useACMEHost = "_wildcard.rab.lol";
    locations."/".proxyPass = "http://localhost:5055";
  };

  security.acme.certs."_wildcard.rab.lol" = {
    domain = "*.rab.lol";
    email = "nikodem@rabulinski.com";
    dnsProvider = "cloudflare";
    credentialFiles.CF_DNS_API_TOKEN_FILE = config.age.secrets.rab-lol-cf.path;
  };
}
