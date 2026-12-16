{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "be-ambitious"
    "be-delusional"
    "be-superintelligent"
    "codex-dynamic-workflows"
    "codex-relay"
    "earn-your-tokens"
    "explain-this"
    "fable-5-2-prompt-audit"
    "harness-audit"
    "modsmith"
    "move-37"
    "prompt-audit"
    "worldview-eval"
    "slop-cold-read"
    "slop-cut"
    "slop-editor"
    "slop-outline"
    "slop-play"
    "slop-short"
    "slop-think"
    "slop-variations"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dannymac180-skills";
  version = "0-unstable-2026-12-09";

  src = fetchFromGitHub {
    owner = "DannyMac180";
    repo = "skills";
    rev = "d31bdc9679ff2e51677981c2d6781cf53669a4f0";
    hash = "sha256-cCb4nZf9nI3tA2xjY6sYS7dcG6afCNrNxQy3OlGJfuM=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/agent-skills" "$out/share/doc/dannymac180-skills"
    for skill in */SKILL.md slop-editor/skills/*/SKILL.md; do
      cp -R "$(dirname "$skill")" "$out/share/agent-skills/"
    done
    cp LICENSE README.md "$out/share/doc/dannymac180-skills/"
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
    description = "Agent skills by DannyMac180";
    homepage = "https://github.com/DannyMac180/skills";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
