{ config, ... }:

let
  user = config.system.primaryUser;
in
{
  system.activationScripts.extraActivation.text = ''
    if [[ "$(systemsetup -getremotelogin | sed 's/Remote Login: //')" == "Off" ]]; then
      launchctl load -w /System/Library/LaunchDaemons/ssh.plist
    fi
  '';

  services.openssh.extraConfig = ''
    AllowUsers ${user}
    PermitRootLogin no
    PasswordAuthentication no
    KbdInteractiveAuthentication no
    AllowAgentForwarding no
  '';

  users.users.${user}.openssh.authorizedKeys.keys = [
    # the same key pi5 accepts, pi5 holds it through sops
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ4qki0FODBJfXYm23oCPW7WvNI7VWf+3JdUryWj3dU8 Mac SSH key"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOhxPCtf2Ub71LYLDeRTiJW/SVT77Hdb//a7URntyV6t iPhone ServerCat"
  ];
}
