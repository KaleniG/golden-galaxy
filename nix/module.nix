# The same module for NixOS and Home Manager; they only differ in where packages go.
packagesPath:
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.golden-galaxy;
in
{
  options.programs.golden-galaxy = {
    enable = lib.mkEnableOption "Golden Galaxy (2013), with Wine. The game itself is added afterwards, with `golden-galaxy install`";

    gameFolder = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "$HOME/Games/GoldenGalaxy";
      description = "The folder the game and your progress are kept in. null means ~/.local/share/golden-galaxy.";
    };

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../package.nix { inherit (cfg) gameFolder; };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { inherit (config.programs.golden-galaxy) gameFolder; }";
      description = "The package with the launcher, the app menu entry and the icon.";
    };
  };

  config = lib.mkIf cfg.enable (lib.setAttrByPath packagesPath [ cfg.package ]);
}
