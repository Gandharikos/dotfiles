{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # Fictional reference for pstack's create-verification-skill; upstream ships no license.
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "verify-atlas"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "verification-skill-example";
  version = "0-unstable-2026-07-30";

  src = fetchFromGitHub {
    owner = "poteto";
    repo = "verification-skill-example";
    rev = "d5abe70d0d8c671672b6cef4069363f26c488feb";
    hash = "sha256-vnev2ylTLdcSAyL2sdl0MmFe7tNg4iyuVtoqATaUYm8=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/agent-skills" "$out/share/doc/verification-skill-example"
    cp -R .cursor/skills/. "$out/share/agent-skills/"
    cp README.md "$out/share/doc/verification-skill-example/"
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
    description = "Example project-local verification skill and feature map";
    homepage = "https://github.com/poteto/verification-skill-example";
    license = lib.licenses.unfree;
    platforms = lib.platforms.all;
  };
})
