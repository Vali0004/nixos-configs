{ pkgs
, ... }:

{
  environment.systemPackages = with pkgs; [
    # Terminal
    alacritty-graphics
    # Key system (remote deploy)
    agenix
    # ADB
    android-tools
    # Better TOP
    btop
    # Remote deploy
    colmena
    # cURL
    curl
    # Claude - Agentic coding agent
    claude-code
    #cli-proxy-api
    # Codex - Agentic coding agent (ChatGPT)
    #codex
    # Antigravity - Agentic coding agent (Google/Gemini)
    antigravity-cli
    # DNS & IP Tool
    dig
    # dos2unix tool
    dos2unix
    # Discord
    (discord.override { withVencord = false; })
    # Simpler Fastfetch Config
    fastfetch-simple
    # Tool used to check file types
    file
    # Screenshot Tool
    flameshot
    # Screenshot Tool (Upload)
    flameshot-upload
    # CLI Fuzzy Finder
    fzf
    # Debugger
    gdb
    # sed
    gnused
    # Hex-Rays IDA Pro 9.0 Beta
    ida-pro
    # I2C Tools
    i2c-tools
    # Internet utilities (ping6, etc.)
    inetutils
    # Internet performance tool
    iperf
    # IRC Client
    irssi
    # JSON parser
    jq
    # Killall (psmisc)
    killall
    # cli unrar
    libarchive
    # Reduced blanking profiles
    libxcvt
    # Wormhole
    magic-wormhole
    # Video Player
    mpv
    # Directory info
    ncdu
    # Node.JS
    nodejs_24
    # Video capture tool
    obs-studio
    # Open-source LLM Coding agent
    opencode
    opencode-claude-auth
    # osu! - Click the circles
    osu-stable
    # Audio Player Control
    playerctl
    # Python
    (python3.withPackages (ps: with ps; [
      beautifulsoup4
      datasets
      ddgs
      numpy
      pip
      py7zr
      requests
      virtualenv
      xxhash
    ]))
    python314Packages.huggingface-hub
    uv
    # Minecraft
    prismlauncher
    # Screen
    screen
    # Verus Miner
    srbminer-multi
    # Skylanders NFC Reader
    skylanders-nfc-reader
    # Ookla Speedtest
    speedtest
    # Payment API - Used for testing
    stripe-cli
    # Syncplay, allows for syncing video streams with others via mpv
    syncplay
    # System stats
    sysstat
    # Unzip
    unzip
    # USB Utils
    usbutils
    # Vulkan
    vulkan-extension-layer
    vulkan-tools
    vulkan-validation-layers
    # wget
    wget
    # Journal software
    doxx
    obsidian
    xournalpp
    zathura
  ];
}
