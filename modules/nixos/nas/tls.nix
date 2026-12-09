{
  pkgs,
  config,
  tailscaleFullDomain,
  ...
}:
let
  certDir = "/var/lib/tls";
  pathKey = "${certDir}/tls-key.pem";
  pathCert = "${certDir}/tls-certificate.pem";
  days = "30";
in
{
  sops.secrets."ca/private_key_pem" = {
    path = "/run/secrets/ca-key.pem";
  };
  sops.secrets."ca/certificate_pem" = {
    path = "/run/secrets/ca-certificate.pem";
  };

  services.radicale.settings.server.certificate = pathCert;
  services.radicale.settings.server.key = pathKey;

  systemd.services."generate-tls-certificate" = {
    description = "Generate TLS certificate for this host";
    wantedBy = [ "multi-user.target" ];
    before = [ "radicale.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = "root";
      Group = "root";
    };
    script = ''
      set -euo pipefail

      mkdir -p ${certDir}

      ${pkgs.openssl}/bin/openssl genpkey -algorithm EC -out ${pathKey} -outpubkey /dev/null -pkeyopt ec_paramgen_curve:P-256
      chmod 640 ${pathKey}
      chown root:${config.services.radicale.group} ${pathKey}

      ${pkgs.openssl}/bin/openssl req -x509 -CA ${config.sops.secrets."ca/certificate_pem".path} -CAkey ${
        config.sops.secrets."ca/private_key_pem".path
      } -key ${pathKey} -subj "/CN=tls" -addext "basicConstraints=critical,CA:FALSE" -addext "keyUsage=critical, digitalSignature" -addext "extendedKeyUsage=critical, serverAuth, clientAuth" -addext "subjectAltName=critical, DNS:${tailscaleFullDomain}" -days ${days} -out ${pathCert}
      chmod 644 ${pathCert}

      systemctl --no-block try-restart radicale.service
    '';
  };

  systemd.timers."generate-tls-certificate" = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };
}
