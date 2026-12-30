{ lib, ... }:
let
  # Root-level templates directory
  templateDir = ../templates;

  # Read directory entries and keep only subdirectories
  entries = builtins.readDir templateDir;
  templateNames = builtins.attrNames (
    lib.attrsets.filterAttrs (_name: typ: typ == "directory") entries
  );
  templates = lib.genAttrs templateNames (name: {
    path = lib.path.append templateDir name;
    description = "Project template: ${name}";
  });

  templateParams = {
    rust = [
      {
        name = "package-name";
        description = "Cargo package and binary name (kebab-case)";
        placeholder = "sample-rust";
      }
      {
        name = "crate-name";
        description = "Rust library crate identifier (snake_case)";
        placeholder = "sample_rust";
      }
    ];
  };
in
{
  # Expose all templates for `nix flake init -t .#<name>` or `nix flake new <dst> -t .#<name>`
  flake.templates = templates;

  # Omnix wraps standard flake templates so `om init .` can present one interactive menu.
  flake.om.templates = lib.mapAttrs (name: template: {
    inherit template;
    params = templateParams.${name} or [ ];
  }) templates;
}
