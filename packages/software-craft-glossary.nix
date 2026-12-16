{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "software-craft-glossary"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "software-craft-glossary";
  version = "0-unstable-2026-12-05";

  src = fetchFromGitHub {
    owner = "Learnmore-smart";
    repo = "software-craft-glossary";
    rev = "c2de6c28d3e2eafcc8226e74880d3a00e22ff4ba";
    hash = "sha256-t1jT6pux/ei8XqOcm99/wWowpSTJYVo5IlGVgsWTkJs=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    skill="$out/share/agent-skills/software-craft-glossary"
    mkdir -p "$skill"
    cp -R SKILL.md LICENSE README.md assets references scripts terms "$skill/"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    # Fail on upstream drift: the explicit skill list must match the shipped SKILL.md set.
    diff -u \
      <(printf '%s\n' ${lib.escapeShellArgs skillNames} | sort) \
      <(cd "$out/share/agent-skills" && for f in */SKILL.md; do dirname "$f"; done | sort)
    for name in ${lib.escapeShellArgs skillNames}; do
      grep -qx "name: $name" "$out/share/agent-skills/$name/SKILL.md"
    done
    runHook postInstallCheck
  '';

  passthru.skills = lib.genAttrs skillNames (
    name: "${finalAttrs.finalPackage}/share/agent-skills/${name}"
  );

  meta = {
    description = "Software craft glossary agent skill";
    homepage = "https://github.com/Learnmore-smart/software-craft-glossary";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
