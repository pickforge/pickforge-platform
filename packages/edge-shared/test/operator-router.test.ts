// Drives the deployed supabase/functions/operator-router/index.ts through its
// Deno.serve callback. Only Deno, the Supabase client and the clock are faked.
import { once } from "node:events";
import { createServer, type RequestListener, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("@pickforge/edge-shared", () => import("../src/index.js"));
vi.mock("@pickforge/billing", () => ({ getCreditBalanceCents: async () => 100 }));
vi.mock("@supabase/supabase-js", () => ({ createClient: () => fakeSupabase }));

// Not a static import: the function needs the Deno global, which tsc does not know.
const FUNCTION_PATH = "../../../supabase/functions/operator-router/index.ts";

type RpcAnswer = { data: unknown; error: unknown };

const rpcCalls: Array<{ fn: string; args: Record<string, unknown> }> = [];
let claim: RpcAnswer;
let release: RpcAnswer;
let claimTakesMs: number;
let clockSkewMs: number;

const emptyQuery = { select: () => emptyQuery, eq: () => emptyQuery, maybeSingle: async () => ({ data: null, error: null }) };
const fakeSupabase = {
  auth: { getUser: async () => ({ data: { user: { id: "user-1" } }, error: null }) },
  from: () => emptyQuery,
  rpc: async (fn: string, args: Record<string, unknown>): Promise<RpcAnswer> => {
    rpcCalls.push({ fn, args });
    if (fn === "consume_router_rate_limit") return { data: true, error: null };
    if (fn === "router_attempt_claim") {
      clockSkewMs += claimTakesMs;
      return claim;
    }
    if (fn === "router_attempt_fail") return release;
    return { data: null, error: { message: `Unexpected rpc: ${fn}` } };
  },
};

describe("operator-router function", () => {
  const env = new Map<string, string>();
  let provider: Server;
  let providerCalls: number;
  let answer: RequestListener;
  let serve: (req: Request) => Promise<Response>;

  beforeEach(async () => {
    rpcCalls.length = 0;
    claim = { data: { outcome: "claimed" }, error: null };
    release = { data: true, error: null };
    // Leaves the provider 200 ms of the default 25 seconds.
    claimTakesMs = 24_800;
    clockSkewMs = 0;
    providerCalls = 0;
    answer = () => {};
    const realNow = performance.now.bind(performance);
    vi.spyOn(performance, "now").mockImplementation(() => realNow() + clockSkewMs);

    provider = createServer((req, res) => {
      providerCalls += 1;
      answer(req, res);
    }).listen(0, "127.0.0.1");
    await once(provider, "listening");

    env.clear();
    for (const name of ["SUPABASE_URL", "SUPABASE_ANON_KEY", "SUPABASE_SERVICE_ROLE_KEY", "OPENAI_API_KEY"]) {
      env.set(name, "test");
    }
    env.set("OPENAI_BASE_URL", `http://127.0.0.1:${(provider.address() as AddressInfo).port}/v1`);
    vi.stubGlobal("Deno", {
      env: { get: (name: string) => env.get(name) },
      serve: (callback: typeof serve) => {
        serve = callback;
      },
    });
    vi.resetModules();
    await import(FUNCTION_PATH);
  });

  afterEach(() => {
    provider.closeAllConnections();
    provider.close();
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  const route = () =>
    serve(
      new Request("https://edge.test", {
        method: "POST",
        headers: { Authorization: "Bearer token", "x-idempotency-key": "attempt-1" },
        body: JSON.stringify({ commandText: "open project Billing" }),
      }),
    );

  it("answers 504 when the provider hangs, counting the time the claim took", async () => {
    const response = await route();

    expect(response.status).toBe(504);
    await expect(response.json()).resolves.toEqual({ error: "provider_timeout" });
    expect(response.headers.get("access-control-allow-origin")).toBe("*");
    expect(response.headers.has("retry-after")).toBe(false);
    expect(providerCalls).toBe(1);
    const claimToken = rpcCalls.find((call) => call.fn === "router_attempt_claim")?.args.new_claim_token;
    expect(claimToken).toEqual(expect.any(String));
    expect(rpcCalls.at(-1)).toMatchObject({
      fn: "router_attempt_fail",
      args: { expected_claim_token: claimToken },
    });
  });

  it("does not call the provider when the claim used all the time", async () => {
    claimTakesMs = 25_000;

    await expect(route()).resolves.toMatchObject({ status: 504 });
    expect(providerCalls).toBe(0);
  });

  it.each([
    ["the release fails", { data: null, error: { message: "database unavailable" } }],
    ["a newer claim owns the key", { data: false, error: null }],
  ])("tells the client when to retry if %s", async (_name, failedRelease) => {
    release = failedRelease;

    const response = await route();

    expect(response.status).toBe(504);
    expect(response.headers.get("retry-after")).toBe("30");
    expect(response.headers.get("access-control-expose-headers")).toBe("retry-after");
  });

  it("answers 503 without claiming or calling the provider when the database has no claim tokens", async () => {
    claim = { data: null, error: { code: "PGRST202", message: "Could not find the function" } };

    const response = await route();

    expect(response.status).toBe(503);
    await expect(response.json()).resolves.toEqual({ error: "hosted_routing_unavailable" });
    expect(response.headers.get("retry-after")).toBe("5");
    expect(response.headers.get("access-control-expose-headers")).toBe("retry-after");
    expect(response.headers.get("access-control-allow-origin")).toBe("*");
    expect(providerCalls).toBe(0);
    expect(rpcCalls.map((call) => call.fn)).toEqual(["consume_router_rate_limit", "router_attempt_claim"]);
  });

  it("closes the provider connection after an error answer", async () => {
    let closed: Promise<unknown> | undefined;
    answer = (_req, res) => {
      closed = once(res, "close");
      res.writeHead(500);
      res.write("partial");
    };
    // Far from the timeout, so only cancelling the body can close it.
    claimTakesMs = 0;

    await expect(route()).resolves.toMatchObject({ status: 500 });
    await closed;
  });

  it.each([
    ["1", 10],
    ["300", 120],
  ])("limits a lease of %s seconds to %i", async (configured, lease) => {
    env.set("ROUTER_ATTEMPT_LEASE_SECONDS", configured);
    claimTakesMs = 120_000;

    await route();

    expect(rpcCalls.find((call) => call.fn === "router_attempt_claim")?.args.lease_seconds).toBe(lease);
  });
});
