{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # The skills expect a project-local brain/ vault; share/brainmaxxing keeps the
  # starter vault, hooks and CLAUDE.md snippet for bootstrapping a project.
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "brain"
    "meditate"
    "plan"
    "reflect"
    "review"
    "ruminate"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "brainmaxxing";
  version = "0-unstable-2026-02-27";

  src = fetchFromGitHub {
    owner = "poteto";
    repo = "brainmaxxing";
    rev = "ec4d8e43dee639d6f5d94aed3ca16af7b298ecfc";
    hash = "sha256-500DuiezEPBOlcPkq8DgNyQbuT+t87t3dV4RyLOLb/Y=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/agent-skills" "$out/share/brainmaxxing" "$out/share/doc/brainmaxxing"
    cp -R .agents/skills/. "$out/share/agent-skills/"
    cp -R brain .claude CLAUDE.md "$out/share/brainmaxxing/"
    cp LICENSE README.md "$out/share/doc/brainmaxxing/"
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
    description = "Persistent markdown memory skills for coding agents";
    homepage = "https://github.com/poteto/brainmaxxing";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
