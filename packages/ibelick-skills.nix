{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "baseline-ui"
    "component-canvas"
    "create-canvas"
    "create-design-md"
    "device-frames"
    "extract-taste"
    "filming-software"
    "fixing-accessibility"
    "fixing-metadata"
    "fixing-motion-performance"
    "improve-ui"
    "photographing-software"
    "refine-taste"
    "session-reels"
    "ui-skills-root"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ibelick-skills";
  version = "0-unstable-2026-12-11";

  src = fetchFromGitHub {
    owner = "ibelick";
    repo = "skills";
    rev = "9cbc21ecaadc099e4ba6478b051b615cbe9d066a";
    hash = "sha256-7NGuKb4bAThvueDIHp69Xk0xffGjQuj1Qo9yLvBmXzs=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/agent-skills" "$out/share/doc/ibelick-skills"
    cp -R skills/. "$out/share/agent-skills/"
    cp LICENSE README.md "$out/share/doc/ibelick-skills/"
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
    description = "UI Skills agent skills by ibelick";
    homepage = "https://github.com/ibelick/skills";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
