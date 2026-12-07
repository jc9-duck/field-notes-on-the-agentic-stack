// Virtual model "router/auto": one entry in /model that picks a real model per
// request. Thinking level is the input: low -> fast/cheap, high -> strong.
// Follow-up requests in the same turn and retries stay on the same model
// (keeps prompt caches and thinking signatures valid).
const BR = "amazon-bedrock";
const LEVELS = {
  // fast/cheap: free + NVIDIA first, Haiku as fallback
  low: [
    ["nvidia", "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning"],
    ["openrouter", "nvidia/nemotron-3.5-lightning:free"],
    [BR, "us.anthropic.claude-haiku-4-5-20251001-v1:0"],
  ],
  // everyday coding: Ergo ($1/$3 per M tokens) first, Sonnet 4.6 as fallback
  medium: [
    [BR, "global.amazon.ergo-1.0"],
    [BR, "us.anthropic.claude-sonnet-4-6"],
    [BR, "us.anthropic.claude-haiku-4-5-20251001-v1:0"],
    ["nvidia", "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning"],
  ],
  // hardest tasks
  high: [
    [BR, "us.anthropic.claude-opus-4-6-v1"],
    [BR, "us.anthropic.claude-opus-4-5-20251101-v1:0"],
    [BR, "us.anthropic.claude-sonnet-4-6"],
  ],
};

export default function (pi) {
  pi.registerVirtualModel({
    provider: "router",
    id: "auto",
    name: "Auto (router)",
    thinkingLevels: ["low", "medium", "high"],
    route(request, ctx) {
      const sticky = request.failed ?? request.previous;
      if (request.reason !== "user" && sticky) {
        return { model: sticky.model, thinkingLevel: sticky.thinkingLevel ?? "medium" };
      }
      const candidates = LEVELS[request.thinkingLevel] ?? LEVELS.medium;
      for (const [provider, id] of candidates) {
        const model = ctx.modelRegistry.find(provider, id);
        if (model) return { model, thinkingLevel: "medium" };
      }
      throw new Error(`router/auto: none of ${candidates.map((c) => c.join("/")).join(", ")} is available`);
    },
  });
}
