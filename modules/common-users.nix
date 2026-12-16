{pkgs, ...}: {
  users.users.akijowski = {
    isNormalUser = true;
    description = "Adam Kijowski";
    extraGroups = ["wheel" "networkmanager"];
    initialPassword = "password123";
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEbCjI+CHR4DJAjZk8zfhcvs/cKks5SFarnI65qTGouk akijowski@mbp14"
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCaffhxx0RUun65sdQ8GKX5BNK7RX8nwWvLveIoSrFvuf+opP6T1E2woHidqdyoCvrbSl7StSsAqYgiQIcQZrfCzzixI6owMRZ4si8LqPVPWA4KwZgkV/gvGXkdVus//zT8ghWn0C0GO6+LCk9VTjeCmr/ebgVCv5RFNZgPEwOSpg7CUHgm6cSKotDyMwRZEHsioeOYLN6qHHgTKThZK3ZfavbK+5Ht6KM2CRgO2lWsQbtGcoUdl/KkzVWfmTZWF+weTyDMbJz1Exx5fT6+zTl/UI69tK35NV1YjwMTnBT+Emv3F5UV5aammnDIXigTNqp6Lg6t4LkwYSCfccYfA8nvlUAQSOCYOY/8VrIEVRAi/pAzXemL2oegReDMbajgcFDNHARFSAWvYpDsmicckNO3o5Soep5aedIQzapq9m7xLmnXvUYmFx0LXhz8jVJk/Mda4MLRcaP/pTHrHtq0OLaYWN/qtWQ50ZRANjwaKCRYQcN+5cOLdgkhRh5g9vAdsk5il0Lmi4m890eUMZGTZaO7ao8pZo8XTM3uO3bbqf+PkRU2WfD/CDNPDJZxLyrcJXl1WLjclkK3Z8EcXcSJTLpnqqClDaEiots5jQOCC6u7lbup/mLRUcm5+d6/RB6w867tMCsFcCFP3ejlRYexdpi6U52Zg2A8vSxTWJeHwKgxEQ== akijowski@personal"
    ];
  };
}
