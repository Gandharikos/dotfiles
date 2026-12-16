{ lib, pkgs, ... }:
let
  # Enabled skills per package in packages/. Each package exposes
  # passthru.skills (name -> store path), so no import-from-derivation is needed.
  enabled = {
    brainmaxxing = [
      "brain"
      "meditate"
      "plan"
      "reflect"
      "review"
      "ruminate"
    ];
    dannymac180-skills = [ "be-delusional" ];
    ibelick-skills = [ "extract-taste" ];
    poteto-how-skill = [ "how" ];
    pstack = [ "statechart" ];
    software-craft-glossary = [ "software-craft-glossary" ];
    verification-skill-example = [ "verify-atlas" ];
  };

  selected = lib.mapAttrsToList (
    package: names: lib.getAttrs names pkgs.dot.${package}.skills
  ) enabled;
  skills = lib.mergeAttrsList selected;
in
{
  # Shared with the per-agent modules in this directory.
  _module.args.ai.skills =
    assert lib.assertMsg (
      lib.length (lib.attrNames skills) == lib.length (lib.concatLists (lib.attrValues enabled))
    ) "ai.skills: duplicate skill names across packages";
    skills;
}
