{ config, lib, ... }:

let
    cfg = config.desktop;
    profile = cfg.theme.zenProfile;
in
{
  config = lib.mkIf (profile != null) {
      home.file = {
        "${profile}/user.js".text = ''
           user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
           user_pref("browser.theme.toolbar-theme", 0);
        '';
        "${profile}/chrome/userChrome.css".text = ''
          @import url("file://${config.home.homeDirectory}/.config/zen/generated/userchrome.css");
        '';
        "${profile}/chrome/userContent.css".text = ''
          @import url("file://${config.home.homeDirectory}/.config/zen/generated/usercontent.css");
        '';
      };
  };
}
