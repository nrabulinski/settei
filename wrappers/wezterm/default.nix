{ pkgs, ... }:
let
  wezterm = pkgs.wezterm.overrideAttrs (prev: {
    patches = prev.patches or [ ] ++ [
      ./cairo-atomic-hotfix.patch
    ];
  });
  # TODO: Remove once cairo vendored by WezTerm builds on darwin again :)
  basePackage = if pkgs.stdenv.hostPlatform.isLinux then pkgs.wezterm else wezterm;
in
{
  wrappers.wezterm = {
    inherit basePackage;
    env.WEZTERM_CONFIG_FILE.value = ./config.lua;
  };
}
