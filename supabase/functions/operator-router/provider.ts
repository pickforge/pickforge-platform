/**
 * Leaves time to release or complete the claim before the lease expires and
 * another caller may call the provider for the same key.
 */
export function providerTimeoutMs(leaseSeconds: number): number {
  return leaseSeconds * 1000 - 5_000;
}

export function isProviderTimeout(error: unknown): boolean {
  return error instanceof DOMException && error.name === "TimeoutError";
}

export async function chatComplete({
  model,
  apiKey,
  baseUrl,
  systemPrompt,
  userPrompt,
  timeoutMs,
}: {
  model: string;
  apiKey: string;
  baseUrl: string;
  systemPrompt: string;
  userPrompt: string;
  timeoutMs: number;
}) {
  if (timeoutMs <= 0) {
    throw new DOMException("No time left to call the provider", "TimeoutError");
  }

  const response = await fetch(`${baseUrl.replace(/\/$/, "")}/chat/completions`, {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}`, "content-type": "application/json" },
    signal: AbortSignal.timeout(timeoutMs),
    body: JSON.stringify({
      model,
      messages: [
        { role: "system", content: systemPrompt },
        { role: "user", content: userPrompt },
      ],
      response_format: { type: "json_object" },
      temperature: 0,
    }),
  });
  if (!response.ok) {
    await response.body?.cancel().catch(() => {});
    throw new Error(`OpenAI chat completion failed with ${response.status}`);
  }

  const body = await response.json();
  const text = body?.choices?.[0]?.message?.content;
  const input = body?.usage?.prompt_tokens;
  const output = body?.usage?.completion_tokens;
  if (typeof text !== "string" || !Number.isSafeInteger(input) || !Number.isSafeInteger(output)) {
    throw new Error("OpenAI chat completion returned an invalid response");
  }

  return { text, usage: { input, output } };
}
