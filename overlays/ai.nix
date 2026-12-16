{ inputs, ... }:
{
  ai =
    final: _prev:
    let
      system = final.stdenv.hostPlatform.system;
      llmAgentPackages = inputs.llm-agents.packages.${system};
    in
    {
      inherit (llmAgentPackages)
        claude-desktop
        qwen-code
        copilot-cli
        chatgpt
        orca
        ;
    };
}
