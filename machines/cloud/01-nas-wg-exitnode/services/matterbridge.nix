{ config
, ... }:

# IRC #puredarwin <-> PureDarwin Discord bridge.
# The whole TOML, tokens included, lives in secrets/matterbridge.age.
# A commented template is in secrets/matterbridge.toml.example.
{
  age.secrets.matterbridge = {
    file = ../../../../secrets/matterbridge.age;
    owner = "matterbridge";
    group = "matterbridge";
  };

  services.matterbridge = {
    enable = true;
    configPath = config.age.secrets.matterbridge.path;
  };

  systemd.services.matterbridge = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
  };
}
