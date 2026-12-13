{lib, ...}: {
  # Flake-level option, readable from every flake-parts module as config.vars.ssh
  options.vars.ssh.userKeys = lib.mkOption {
    type = lib.types.attrsOf lib.types.singleLineStr;
    default = {};
    description = "Public user SSH keys, keyed by host name.";
  };

  config.vars.ssh.userKeys = {
    "2700X-PC" = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDYCKpFXIznvwCWJs14fEGbTrF1vsQrZ3voILGPG7kal bence@2700X-PC";
    "7900-PC" = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKH19+yh1CAENu3POBDjioxiHVVPotJ97VUNsJ4skuW9 bence@7900-PC";
    "flex" = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIHuc1c52viykP3DDVywW9XsTtPxnzs1WGW7gP+nSPS1 bence@flex";
  };

  options.vars.ssh.hostKeys = lib.mkOption {
    type = lib.types.attrsOf lib.types.singleLineStr;
    default = {};
    description = "Public host SSH keys, keyed by host name.";
  };

  config.vars.ssh.hostKeys = {
    #"2700X-PC" = "";
    "7900-PC" = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOFtOxFIFJGPS/4PgINn3jPJZh/UTGK3SVpb7kBmOnLO";
    #"flex" = "";
  };
}
