{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "how"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "poteto-how-skill";
  version = "0-unstable-2026-04-14";

  src = fetchFromGitHub {
    owner = "poteto";
    repo = "how";
    rev = "b1ef42969ea7a2bb50aa26c2480274828a0385e7";
    hash = "sha256-M8TC6vOXb9EzqYTR+OCA9ExoWVJT8NbhRmFGLpcE9ic=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/agent-skills" "$out/share/doc/poteto-how-skill"
    cp -R skills/. "$out/share/agent-skills/"
    cp LICENSE README.md "$out/share/doc/poteto-how-skill/"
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
    description = "Standalone codebase architecture explanation skill by poteto";
    homepage = "https://github.com/poteto/how";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
