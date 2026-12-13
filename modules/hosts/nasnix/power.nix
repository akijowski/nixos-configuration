{
  pkgs,
  lib,
  ...
}: let
  # Data disks (exclude /dev/sda - VM system disk)
  dataDisks = [
    "/dev/sdb"
    "/dev/sdc"
    "/dev/sdd"
    "/dev/sde"
    "/dev/sdf"
    "/dev/sdg"
  ];

  # Spin-down timeout: 248 = 4 hours
  spinDownTimeout = 248; # 4 hours
in {
  environment.systemPackages = with pkgs; [
    hdparm
    smartmontools
  ];

  services.smartd = {
    enable = true;
    devices = [
      {
        device = "/dev/sdb";
      }
      {
        device = "/dev/sdc";
      }
      {
        device = "/dev/sdd";
      }
      {
        device = "/dev/sde";
      }
      {
        device = "/dev/sdf";
      }
      {
        device = "/dev/sdg";
      }
    ];
  };
  # Set HDD spin-down timer
  systemd.services.set-hdd-spin-down = {
    description = "Set HDD spin-down timer to ${toString spinDownTimeout} (4 hours)";
    after = ["local-fs.target"];
    wants = ["local-fs.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.hdparm}/bin/hdparm -S ${toString spinDownTimeout} ${lib.concatStringsSep " " dataDisks}";
      RemainAfterExit = true;
    };
  };
  # Make sure all SCSI disks are safely spun down
  # By default when a disk is attached to an HBA this setting is disabled
  # That means during a shutdown the disk is suddenly halted, causing excessive
  # wear
  # See: https://romaco.ca/blog/2017/08/06/how-to-spin-down-hard-disks-at-shutdown-on-lsi-hbas-on-linux/
  systemd.services.scsi-power-down = {
    description = "Configure SCSI disks to safely power down";
    after = ["local-fs.target"];
    wants = ["local-fs.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "for i in /sys/class/scsi_disk/*/manage_system_start_stop; do echo 1 > $i; done;";
      RemainAfterExit = true;
    };
  };
}
