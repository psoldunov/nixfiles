{
  programs.bun = {
    enable = true;
    enableGitIntegration = true;
    # On top of the shared list in modules/home/programs/bun.nix. None of
    # these are in nixpkgs; the Macs get all but webflow-cli from Homebrew
    # (modules/darwin/homebrew.nix).
    globalPackages = [
      "@sanity/cli"
      "@webflow/webflow-cli"
      "fallow"
      "neonctl"
      "vercel"
    ];
  };
}
