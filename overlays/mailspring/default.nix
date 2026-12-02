# Mailspring 1.26.2 plays its sounds (new mail, hit send, sent) from
# mailspring://custom-sounds/*.ogg, which its protocol.handle answers with a
# constructed 200 Response. Since Electron 44.11.5 carries Chromium's
# cherry-pick fb2af07952f5 ("Validate data origin before mutating UrlData or
# redirecting"), loading such a response into an <audio> element fails a CHECK
# in ResourceMultiBufferDataProvider::DidReceiveResponse. The window's renderer
# dies with SIGTRAP and the window freezes on its last frame, so Mailspring
# froze whenever mail arrived or was sent.
#
# The patch registers the same .ogg files by their path inside app.asar, which
# SoundRegistry already supports; those load through file:// and play.
#
# shortcut: patches Mailspring's sound registration around a Chromium CHECK;
# drop once Mailspring stops playing sounds from mailspring:// or Electron 44
# stops crashing on them. Electron 44.12.0 still has the cherry-pick.
final: prev: {
  mailspring = prev.mailspring.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./sounds-from-file-paths.patch];
  });
}
