{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
  ...
}:
let
  # Skills link to siblings (../<name>/SKILL.md) and plugin docs (../../docs), so the
  # whole plugin tree is kept and share/agent-skills points into it.
  # Listed explicitly so modules can map skill names without import-from-derivation.
  skillNames = [
    "architect"
    "arena"
    "automate-me"
    "benchmark-checklist"
    "blast-radius"
    "bro"
    "correct"
    "create-formal-verification-skill"
    "create-verification-skill"
    "figure-it-out"
    "how"
    "in-your-own-words"
    "interrogate"
    "ketchup"
    "ketchup-video"
    "maintain-formal-verification-skill"
    "maintain-verification-skill"
    "make-bot-ui"
    "no-comments"
    "no-prose"
    "poteto-help"
    "poteto-mode"
    "principle-attack-the-premise"
    "principle-boundary-discipline"
    "principle-build-the-lever"
    "principle-encode-lessons-in-structure"
    "principle-exhaust-the-design-space"
    "principle-experience-first"
    "principle-explain-the-number"
    "principle-fix-root-causes"
    "principle-foundational-thinking"
    "principle-guard-the-context-window"
    "principle-laziness-protocol"
    "principle-make-operations-idempotent"
    "principle-migrate-callers-then-delete-legacy-apis"
    "principle-minimize-reader-load"
    "principle-model-the-domain"
    "principle-never-block-on-the-human"
    "principle-outcome-oriented-execution"
    "principle-prove-it-works"
    "principle-redesign-from-first-principles"
    "principle-separate-before-serializing-shared-state"
    "principle-sequence-verifiable-units"
    "principle-subtract-before-you-add"
    "principle-test-behavior-not-implementation"
    "principle-type-system-discipline"
    "recall"
    "reflect"
    "reframe"
    "setup-pstack"
    "sharpen"
    "show-me-your-work"
    "statechart"
    "swarm"
    "tdd"
    "teach"
    "technical-writing"
    "typescript-best-practices"
    "unslop"
    "why"
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pstack";
  version = "0.15.51-unstable-2026-12-15";

  src = fetchFromGitHub {
    owner = "cursor";
    repo = "plugins";
    rev = "ddb8f8d2a0ba1b73f23431b5f03c80a3dfc6a108";
    hash = "sha256-XQUH3/ZX6ZBbgRhx6F/h7C547eqPr30eeje4vzFHINA=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share"
    cp -R pstack "$out/share/pstack"
    ln -s pstack/skills "$out/share/agent-skills"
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
    description = "pstack agent workflow skills by Lauren Tan (cursor/plugins)";
    homepage = "https://github.com/cursor/plugins/tree/main/pstack";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
