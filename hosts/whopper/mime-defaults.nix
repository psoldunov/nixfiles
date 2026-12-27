# Default applications for Whopper. Single source for both the system-wide
# list (modules/desktop-environment.nix -> /etc/xdg/mimeapps.list) and the
# user-level list (home/xdg/mimeapps.nix -> ~/.config/mimeapps.list); see the
# latter for why both exist. The two lists used to be maintained by hand and
# drifted apart.
#
# Values are desktop-file IDs as installed under share/applications. Desktop
# handlers are the KDE apps the plasma6 module ships (Dolphin, Okular,
# Gwenview, Ark, Elisa); MIME keys are the canonical shared-mime-info names.
let
  browser = "zen.desktop";
  # Wye (home/programs/wye.nix) picks the browser for every web link; its
  # desktop entry claims only the http and https schemes, so local HTML files
  # and the other browser schemes stay with Zen.
  linkPicker = "dev.soldunov.wye.desktop";
  # Thunderbird comes from home/packages.nix and takes mail, calendar invites
  # and contacts. Mailspring stays installed beside it
  # (modules/desktop-environment.nix) but holds no default.
  mail = "thunderbird.desktop";
  editor = "code.desktop";
  imageViewer = "org.kde.gwenview.desktop";
  videoPlayer = "mpv.desktop";
  musicPlayer = "org.kde.elisa.desktop";
  archiver = "org.kde.ark.desktop";
  torrentClient = "org.equeim.Tremotesf.desktop";
  spotify = "spotify.desktop";
  telegram = "org.telegram.desktop.desktop";
  # Notion Calendar comes from home/programs/notion-calendar.nix.
  notionCalendar = "notion-calendar.desktop";

  # Map every MIME type in `types` to the same handler.
  handledBy = handler: types:
    builtins.listToAttrs (map (type: {
        name = type;
        value = handler;
      })
      types);
in
  handledBy browser [
    "text/html"
    "application/xhtml+xml"
    "application/x-extension-htm"
    "application/x-extension-html"
    "application/x-extension-shtml"
    "application/x-extension-xhtml"
    "application/x-extension-xht"
    "x-scheme-handler/chrome"
    "x-scheme-handler/about"
    "x-scheme-handler/unknown"
  ]
  // handledBy linkPicker [
    "x-scheme-handler/http"
    "x-scheme-handler/https"
  ]
  # Thunderbird takes the mailto scheme, single .eml files, .ics and .vcs
  # invites and .vcf contacts. Feeds and the news and webcal schemes have no
  # default.
  // handledBy mail [
    "x-scheme-handler/mailto"
    "message/rfc822"
    "text/calendar"
    "text/x-vcalendar"
    "text/vcard"
  ]
  # cron:// carries Notion Calendar's sign-in back from the browser.
  // handledBy notionCalendar [
    "x-scheme-handler/cron"
  ]
  // handledBy imageViewer [
    "image/jpeg"
    "image/png"
    "image/svg+xml"
    "image/gif"
    "image/webp"
    "image/avif"
  ]
  // handledBy videoPlayer [
    "video/mp4"
    "video/webm"
    "video/x-matroska"
  ]
  // handledBy musicPlayer [
    "audio/mpeg"
    "audio/flac"
    "audio/ogg"
    "audio/x-vorbis+ogg"
    "audio/x-opus+ogg"
    "audio/mp4"
    "audio/vnd.wave"
  ]
  // handledBy archiver [
    "application/zip"
    "application/x-7z-compressed"
    "application/vnd.rar"
    "application/gzip"
    "application/x-tar"
    "application/x-compressed-tar"
    "application/x-xz-compressed-tar"
    "application/x-zstd-compressed-tar"
  ]
  // handledBy torrentClient [
    "x-scheme-handler/magnet"
    "application/x-bittorrent"
  ]
  // handledBy spotify [
    "x-scheme-handler/spotify"
  ]
  // handledBy telegram [
    "x-scheme-handler/tg"
    "x-scheme-handler/tonsite"
  ]
  // {
    # Listed in preference order: yazi only opens folders if Dolphin cannot.
    "inode/directory" = ["org.kde.dolphin.desktop" "yazi.desktop"];
    "application/pdf" = "okularApplication_pdf.desktop";
    "text/plain" = editor;
    # Notion's desktop entry claims text/markdown, which would outrank the
    # text/plain fallback. Keep Markdown files in the editor.
    "text/markdown" = editor;
    "application/lrf" = "calibre-lrfviewer.desktop";

    "x-scheme-handler/vscode" = "code-url-handler.desktop";
    "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
    "x-scheme-handler/heroic" = "com.heroicgameslauncher.hgl.desktop";
    "x-scheme-handler/discord" = "discord.desktop";
    "x-scheme-handler/slack" = "slack.desktop";
    "x-scheme-handler/abc" = "plexamp.desktop";
    "x-scheme-handler/figma" = "figma.desktop";
    "x-scheme-handler/linear" = "linear.desktop";
    "x-scheme-handler/openpencil" = "OpenPencil.desktop";
    "x-scheme-handler/notion" = "notion.desktop";
    "x-scheme-handler/numero" = "dev.soldunov.numero.desktop";
    # Amp's sign-in returns through the second scheme.
    "x-scheme-handler/amp" = "amp-desktop.desktop";
    "x-scheme-handler/com.ampcode.amp.linux.auth" = "amp-desktop.desktop";
    # SteamGridDB's "Boop" buttons; sgdboop comes from modules/packages.nix.
    "x-scheme-handler/sgdb" = "com.steamgriddb.SGDBoop.desktop";
  }
