{
  config.services.immich = {
    host = "youko";
    ports = [
      # Web UI
      2283
      # Immich ML
      3003
    ];
    module = { config, ... }: {
      age.secrets.kanidm-immich-secret = {
        file = ../secrets/kanidm-immich-secret.age;
        owner = config.services.immich.user;
      };

      services.immich = {
        enable = true;
        mediaLocation = "/media/immich";
        accelerationDevices = [ "/dev/dri/renderD128" ];
        settings = {
          backup.beta = false;
          ffmpeg.realtime.enabled = false;
          image = {
            preview.progressive = false;
            thumbnail.progressive = false;
            thumbnail.size = 250;
          };
          integrityChecks = {
            checksumFiles = {
              cronExpression = "0 03 * * *";
              enabled = true;
              percentageLimit = 1;
              timeLimit = 3600000;
            };
            missingFiles = {
              cronExpression = "0 03 * * *";
              enabled = true;
            };
            untrackedFiles = {
              cronExpression = "0 03 * * *";
              enabled = true;
            };
          };
          job = {
            editor.concurrency = 2;
            integrityCheck.concurrency = 1;
            workflow.concurrency = 5;
          };
          machineLearning = {
            clip.modelName = "ViT-B-32__openai";
            urls = [ "http://localhost:3003" ];
          };
          newVersionCheck.enabled = false;
          oauth = {
            enabled = true;
            accountManagementUrl = "";
            allowInsecureRequests = false;
            autoLaunch = true;
            autoRegister = true;
            buttonText = "Login with kanidm";
            clientId = "immich";
            clientSecret._secret = config.age.secrets.kanidm-immich-secret.path;
            issuerUrl = "https://auth.rab.lol/oauth2/openid/immich";
            prompt = "";
            roleClaim = "groups";
            scope = "openid email profile";
            signingAlgorithm = "ES256";
            storageLabelClaim = "preferred_username";
            storageQuotaClaim = "immich_quota";
            timeout = 30000;
            tokenEndpointAuthMethod = "client_secret_basic";
          };
          passkey.enabled = false;
          server = {
            externalDomain = "https://gallery.rab.lol";
            publicUsers = true;
          };
          storageTemplate = {
            enabled = true;
            hashVerificationEnabled = true;
            template = "{{y}}/{{MM}}/{{dd}}/{{filename}}";
          };
        };
      };

      services.nginx.virtualHosts."gallery.rab.lol" = {
        forceSSL = true;
        useACMEHost = "_wildcard.rab.lol";
        locations."/" = {
          proxyPass = "http://localhost:2283";
          proxyWebsockets = true;
        };
        extraConfig = ''
          proxy_request_buffering off;
          client_max_body_size 24G;
        '';
      };
    };
  };
}
