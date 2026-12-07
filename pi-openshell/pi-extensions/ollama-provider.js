// Ollama on the host Mac. Fail-soft: inside the sandbox the host is only
// reachable if network policy allows it, so skip registration instead of
// throwing at Pi startup.
export default async function (pi) {
  const baseUrl = "http://host.docker.internal:11434/v1";
  let payload;
  try {
    const res = await fetch(`${baseUrl}/models`, { signal: AbortSignal.timeout(2000) });
    payload = await res.json();
  } catch {
    return;
  }

  pi.registerProvider("ollama", {
    name: "Ollama (local)",
    baseUrl,
    apiKey: "ollama",
    api: "openai-completions",
    models: payload.data.map((m) => ({
      id: m.id,
      name: m.id,
      reasoning: false,
      input: ["text"],
      cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
      contextWindow: 8192,
      maxTokens: 4096,
    })),
  });
}
