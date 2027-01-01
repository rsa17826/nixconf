{
  userConfig,
  inputs,
  hostName,
  lib,
  pkgs,
  listDir,
  ...
}:
let
  sudoKeepVars = [
    "EDITOR"
    "VISUAL"
    "NIXOS_LABEL_VERSION"
    "NIXOS_LABEL"
  ];
  pwashare-fw = pkgs.writeShellApplication {
    name = "pwashare-fw";
    runtimeInputs = [ pkgs.iptables ];
    text = builtins.readFile ./shellScripts/pwashare/pwashare-fw.sh;
  };
in
{
  environment = {
    systemPackages = [ pwashare-fw ];
    variables = {
      EDITOR = "codium --wait";
      SOPS_EDITOR = "codium --wait";
      VISUAL = "codium --wait";
      HYPRCURSOR_THEME = "mew";
      # QT_STYLE_OVERRIDE = "adwaita-dark";
    };
  };
  imports = [
    ./alias.nix

  ]
  ++ (listDir ./. (p: ./${p}/conf.nix));
  services = {
    gnome = {
      at-spi2-core = {
        enable = true;
      };
    };

    udev = {
      extraRules = ''
        KERNEL=="uinput", GROUP="input", MODE="0660"
        KERNEL=="tty0", GROUP="tty", MODE="0660"
      '';
      # ACTION=="add", SUBSYSTEM=="leds", KERNEL=="*::scrolllock", GROUP="video", MODE="0664"
    };

    speechd = {
      # Enable the Speech Dispatcher daemon
      enable = true;
    };

    udisks2 = {
      enable = true;
    };
    xserver = {
      videoDrivers = [ "nvidia" ];
    };
    journald = {
      # keyd = {
      #   enable = true;
      #   keyboards = {
      #     default = {
      #       ids = [ "*" ];
      #       settings = {
      #         main = {
      #           numlock = "noop";
      #           capslock = "overload(control, esc)";
      #           # numlock = "repeat";
      #         };
      #       };
      #     };
      #   };
      # };
      # opensnitch = {
      #   enable = true;
      # };

      settings = {
        Journal = {
          Storage = "persistent";
        };
      };
    };
    resolved = {
      enable = false;
    };
  };
  boot = {
    kernel = {
      sysctl = {
        # NOTE The SysRq key sequence relies on holding Alt + SysRq (often the Print Screen key) while typing the letters R - E - I - S - U - B in order, pausing 2 to 3 seconds between each letter.The REISUB Sequence ExplainedKeyActionPurposeRunRawTakes keyboard control away from the frozen display server (X11/Wayland) and returns it to the kernel.EtErmSends SIGTERM to all running processes, giving them a chance to shut down gracefully.IkIllSends SIGKILL to any stubborn processes that failed to terminate.SSyncFlushes unwritten data from RAM to your storage drives to prevent filesystem corruption.UUnmountRemounts all filesystems as read-only to safeguard your data.BreBootImmediately reboots the computer.
        "kernel.sysrq" = 1;
        "kernel.yama.ptrace_scope" = 0;
        "kernel.core_pattern" = "|/bin/false";
        "vm.swappiness" = 10;
      };
    };

    kernelModules = [ "uinput" ];

    loader = {
      efi = {
        canTouchEfiVariables = true;
      };
      systemd-boot = {
        enable = true;
        configurationLimit = 35;
      };
    };
    # boot = {
    #   # Use latest kernel.
    #   # kernelPackages = pkgs.linuxPackages_latest;
    #   # kernelPackages = pkgs.linuxPackages;
    # };
    kernelPackages = pkgs.linuxPackages;
    tmp = {
      cleanOnBoot = true;
    };
  };
  security = {
    wrappers = {
      fusermount = {
        setuid = true;
        owner = "root";
        group = "root";
        source = "${pkgs.fuse3}/bin/fusermount3";
      };
    };
    pam = {
      services = {
        hyprlock = {
          text = ''
            auth include login
          '';
        };
      };
    };
    # wrappers = {
    #   pince = {
    #     source = "${pkgs.pince}/bin/pince";
    #     capabilities = "cap_sys_ptrace+eip";
    #     owner = "root";
    #     group = "root";
    #   };
    # };

    sudo = {
      extraConfig = ''
        Defaults env_keep += "${lib.concatStringsSep " " sudoKeepVars}"
      '';
      extraRules = [
        {
          groups = [ "users" ];
          commands = [
            {
              command = "/run/current-system/sw/bin/shutdown";
              options = [ "NOPASSWD" ];
            }
            {
              command = "/run/current-system/sw/bin/reboot";
              options = [ "NOPASSWD" ];
            }
          ];
        }
        {
          users = [ "${userConfig.uname}" ];
          commands = [
            {
              command = "/run/current-system/sw/bin/nixos-rebuild";
              options = [ "NOPASSWD" ];
            }
            {
              command = "/etc/profiles/per-user/nyx/bin/githubNotifications";
              options = [
                "NOPASSWD"
                # "NOEXEC"
              ];
            }
            {
              command = "/run/current-system/sw/bin/pwashare-fw";
              options = [ "NOPASSWD" ];
            }
          ];
        }
      ];
      enable = true;
    };
    # networking = {
    #   wireless = {
    #     enable = true;
    #   };
    #   proxy = {
    #     # Enables wireless support via wpa_supplicant.
    #     # Configure network proxy if necessary
    #     default = "http://user:password@proxy:port/";
    #     noProxy = "127.0.0.1,localhost,internal.domain";
    #   };
    # };
    # services = {
    #   printing = {
    #     # Enable CUPS to print documents.
    #     enable = true;
    #   };
    # };
    # rtkit = {
    #   # Enable sound with pipewire.
    #   enable = true;
    # };
  };
  nixpkgs = {
    overlays = [
      (final: prev: {
        portablemc = prev.portablemc.overrideAttrs (old: {
          unwrapped = old.unwrapped.overrideAttrs (unwrappedOld: {
            nativeBuildInputs = (unwrappedOld.nativeBuildInputs or [ ]) ++ [
              final.pkg-config
            ];

            buildInputs = (unwrappedOld.buildInputs or [ ]) ++ [
              final.zstd
            ];

            PKG_CONFIG_PATH = final.lib.makeSearchPath "lib/pkgconfig" [
              final.zstd.dev
            ];
          });
        });
      })
      (final: prev: {
        pkgsi686Linux = prev.pkgsi686Linux.extend (
          _: p: {
            openldap = p.openldap.overrideAttrs (_: {
              doCheck = false;
            });
          }
        );
      })
    ];
    config = {
      allowUnfreePredicate =
        pkg:
        builtins.elem (pkgs.lib.getName pkg) [
          "cuda_nvrtc"
          "cuda_cccl"
          "cuda_cudart"
          "cuda_nvcc"
          "cuda_nvml_dev"
          "libcublas"
          "nvidia-x11"
          "nvidia-settings"
          "nvidia-persistenced"
          "nvidia-kernel-modules"
          "steam"
          "steam-original"
          "steam-unwrapped"
          "steam-with-millennium"
        ];
    };
  };
  nix = {
    registry = {
      nixpkgs = {
        # 1. This pins the 'nixpkgs' flake to your system's input
        flake = inputs.nixpkgs;
      };
    };

    # 2. This maps the legacy <nixpkgs> path to your flake's nixpkgs
    # (Fixes older tools that don't know about flakes yet)
    settings = {
      auto-optimise-store = true;
      nix-path = [ "nixpkgs=${inputs.nixpkgs.outPath}" ];
      substituters = [ "https://hyprland.cachix.org" ];
      trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
      trusted-substituters = [ "https://hyprland.cachix.org" ];
    };
  };

  console = {
    useXkbConfig = true;
  };
  fonts = {
    packages =
      with pkgs;
      with nerd-fonts;
      [
        jetbrains-mono
        hack
        noto-fonts-cjk-sans
        noto-fonts-cjk-serif
        noto-fonts-color-emoji
      ];
    fontconfig = {
      enable = true;
      defaultFonts = {
        sansSerif = [
          "Hack Nerd Font Propo"
          "JetBrainsMono Nerd Font Propo"
          "Noto Sans CJK JP"
          "Noto Sans CJK KR"
          "Noto Sans CJK SC"
          "Noto Sans CJK TC"
        ];
        serif = [
          "Hack Nerd Font Propo"
          "JetBrainsMono Nerd Font Propo"
          "Noto Serif CJK JP"
          "Noto Serif CJK KR"
          "Noto Serif CJK SC"
          "Noto Serif CJK TC"
        ];
        monospace = [
          "Hack Nerd Font Mono"
          "JetBrainsMono Nerd Font Mono"
          "Noto Sans Mono CJK JP"
          "Noto Sans Mono CJK KR"
          "Noto Sans Mono CJK SC"
          "Noto Sans Mono CJK TC"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };
  hardware = {
    graphics = {
      enable32Bit = true;
      enable = true;
    };
    bluetooth = {
      enable = true;
    };
    nvidia-container-toolkit = {
      enable = true;
    };
    nvidia = {
      modesetting = {
        # Modesetting is required for most modern Wayland/X11 setups
        enable = true;
      };

      # This is the line Nix is complaining about:
      # Set to false because you have a Maxwell (GM200) GPU.
      open = false;

      # Enable the Nvidia settings menu
      nvidiaSettings = true;

      # Optionally, specify the package to ensure you stay on a compatible version
      # package = pkgs.linuxPackages_6_18.nvidiaPackages.stable;
      package = pkgs.linuxPackages_6_18.nvidiaPackages.legacy_580;
    };
    uinput = {
      # TODO
      # uinput things
      enable = true;
    };
  };
  programs = {
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        # Core X11
        libX11
        libXcursor
        libXext
        libSM
        libICE
        libXrender
        libXi
        libXinerama
        libXrandr
        libxcb
        libXxf86vm
        # Input & fonts
        libxkbcommon
        fontconfig

        # Wayland (fallback)
        wayland

        # Graphics
        libGL
        vulkan-loader

        glibc
        icu
        gcc
        zlib
        openssl

        libdecor
        # Audio
        libpulseaudio
        alsa-lib

        libvorbis
        libogg
        libGLU
        gtk3
        pango
        harfbuzz
        at-spi2-atk
        cairo
        gdk-pixbuf
        glib
      ];
    };
  };
  documentation = {
    man = {
      cache = {
        enable = false;
      };
    };
    nixos = {
      enable = false;
    };
  };

  systemd = {
    services = {
      NetworkManager-wait-online = {
        enable = false;
      };
      # nix-custom-gc = {
      #   description = "Custom GFS Garbage Collection";
      #   serviceConfig = {
      #     Type = "oneshot";
      #     ExecStart = "/etc/profiles/per-user/nyix/bin/customGC";
      #   };
      # };
    };
    user = {
      timers = {
        gh-repo-list-fetch-repos = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "1min";
            OnUnitActiveSec = "3d";
            Persistent = true;
          };
        };
      };
      services = {
        gh-repo-list-fetch-repos = {
          path = with pkgs; [
            git
            gh
          ];
          serviceConfig = {
            Type = "oneshot";
            WorkingDirectory = "/home/${userConfig.uname}/projects/gh-repo-list";
            ExecStart = (
              with pkgs;
              "${writeShellScript "fetch-repos" ''
                set -eu
                export GIT_TERMINAL_PROMPT=0

                GITHUB_USERNAME="rsa17826" GITHUB_TOKEN=$(cat "/run/secrets/GITHUB_TOKEN") ${nodejs}/bin/node /home/${userConfig.uname}/projects/gh-repo-list/scripts/fetch-repos.js
                ${git}/bin/git add -A
                ${git}/bin/git diff --cached --quiet || ${git}/bin/git commit -m "repo list updated"
                ${git}/bin/git push -u origin main
              ''}"
            );
          };
        };
        flashback = {
          wantedBy = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];

          path = with pkgs; [
            gpu-screen-recorder
            coreutils
            bash
            systemd # systemd-notify
          ];

          serviceConfig = {
            ExecStart = "${pkgs.writeShellScript "flashback-start" ''
              gpu-screen-recorder \
              -w region \
              -region 1920x1050+0+1080 \
              -f 30 \
              -a default_output \
              -r 300 \
              -c mp4 \
              -k h264_vulkan \
              -bm qp \
              -q high \
              -fm cfr \
              -o ~/videos/flashback \
                > >(while IFS= read -r line; do
                      echo "$line"
                      [[ "$line" == *"update fps"* ]] && systemd-notify WATCHDOG=1
                    done) 2>&1 &
              echo $! > /tmp/gpu-screen-recorder-flashback.pid
              systemd-notify --ready
              wait $!
            ''}";

            Type = "notify";
            NotifyAccess = "all"; # pings come from the subshell, not the main PID
            WatchdogSec = "15s";
            TimeoutStopSec = "10s"; # a hung gsr ignores SIGTERM; don't wait 90s for SIGKILL
            Restart = "on-failure"; # watchdog timeout counts as a failure
            RestartSec = "5s";
            KillMode = "mixed";
          };
        };
        dynamicRebinds = {
          wantedBy = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];

          serviceConfig = {
            ExecStart = "/home/nyix/projects/dynamicRebinds/dynamicRebinds";
            Restart = "on-failure";
            RestartSec = "5s";
            KillMode = "mixed";
          };
        };
        input-manager = {
          description = "Input Manager";
          wantedBy = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];

          serviceConfig = {
            ExecStart = "/etc/profiles/per-user/${userConfig.uname}/bin/input-manager k \"id:usb-0c45_USB_Wired_Keyboard-event-kbd\" m \"id:usb-04d9_USB_Gaming_Mouse-event-mouse\" k \"id:usb-04d9_USB_Gaming_Mouse-if01-event-kbd\" maxX 32767 maxY 32767";
            Restart = "on-failure";
            RestartSec = "5s";
            KillMode = "mixed";
          };
        };
        macro-recorder = {
          wantedBy = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];
          path = with pkgs; [
            xdg-utils
          ];

          serviceConfig = {
            Environment = "PATH=/etc/profiles/per-user/${userConfig.uname}/bin:/run/current-system/sw/bin/:/home/${userConfig.uname}/.nix-profile/bin/";
            ExecStart = "/etc/profiles/per-user/${userConfig.uname}/bin/macro-recorder";
            Restart = "on-failure";
            RestartSec = "5s";
            KillMode = "mixed";
            PassEnvironment = [
              "DISPLAY"
              "WAYLAND_DISPLAY"
              "XDG_CURRENT_DESKTOP"
              "DBUS_SESSION_BUS_ADDRESS"
              # "PATH"
            ];
          };
        };
        autocorrect = {
          description = "Autocorrect Daemon";
          wantedBy = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];

          serviceConfig = {
            ExecStart = "/etc/profiles/per-user/${userConfig.uname}/bin/autocorrect --capsHasBeenDisabled";
            Restart = "on-failure";
            RestartSec = "5s";
            KillMode = "mixed";
          };
        };
        # autoclicker = {
        #   description = "Autoclicker Daemon";
        #   wantedBy = [ "graphical-session.target" ];
        #   after = [
        #     "graphical-session.target"
        #     "input-manager.service"
        #   ];
        #   requires = [ "input-manager.service" ];

        #   serviceConfig = {
        #     ExecStart = "/etc/profiles/per-user/${userConfig.uname}/bin/go-autoclicker startAutoclicker";
        #     Restart = "on-failure";
        #     RestartSec = "2s";
        #   };
        # };
      };
    };
    # timers = {
    #   nix-custom-gc = {
    #     wantedBy = [ "timers.target" ];
    #     timerConfig = {
    #       OnCalendar = "daily";
    #       Persistent = true;
    #     };
    #   };
    # };
  };
  networking = {
    hostName = "${hostName}";
  };
  system = {
    stateVersion = "25.05";
  };
}
