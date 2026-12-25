import { createClient } from "@supabase/supabase-js";
import { getCreditBalanceCents } from "@pickforge/billing";
import {
  createCallerSupabaseFactory,
  createOperatorRouterHandler,
  createRequiredEnv,
  corsHeaders,
  corsPreflightResponse,
  EdgeSharedError,
  jsonResponse,
  withCors,
} from "@pickforge/edge-shared";
import { boundLeaseSeconds, trackAttempt } from "./attempt.ts";
import { chatComplete, isProviderTimeout } from "./provider.ts";

const requiredEnv = createRequiredEnv(Deno.env);
const supabaseUrl = requiredEnv("SUPABASE_URL");
const supabaseAnonKey = requiredEnv("SUPABASE_ANON_KEY");
const serviceSupabase = createClient(supabaseUrl, requiredEnv("SUPABASE_SERVICE_ROLE_KEY"), {
  auth: { autoRefreshToken: false, persistSession: false },
});
const createCallerSupabase = createCallerSupabaseFactory({ createClient, supabaseUrl, supabaseAnonKey });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return corsPreflightResponse();
  }

  const apiKey = Deno.env.get("OPENAI_API_KEY");
  if (apiKey === undefined || apiKey.length === 0) {
    return respond(503, {
      error: "hosted_routing_not_configured",
      message: "Hosted routing is not configured",
    });
  }

  const attemptLeaseSeconds = boundLeaseSeconds(readPositiveIntegerEnv("ROUTER_ATTEMPT_LEASE_SECONDS", 30));
  const attempt = trackAttempt((fn, args) => serviceSupabase.rpc(fn, args), attemptLeaseSeconds);
  let providerTimedOut = false;
  const handler = createOperatorRouterHandler({
    supabase: createCallerSupabase(req),
    serviceSupabase: { from: (table) => serviceSupabase.from(table), rpc: attempt.rpc },
    getCreditBalance: (userId) => getCreditBalanceCents({ supabase: serviceSupabase, userId }),
    consumeRateLimit,
    chatComplete: async (options) => {
      try {
        return await chatComplete({ ...options, timeoutMs: attempt.providerTimeLeftMs() });
      } catch (error) {
        providerTimedOut = isProviderTimeout(error);
        throw error;
      }
    },
    model: Deno.env.get("OPENAI_ROUTER_MODEL") ?? "gpt-5.4-mini",
    apiKey,
    baseUrl: Deno.env.get("OPENAI_BASE_URL") ?? "https://api.openai.com/v1",
    creditCostCents: readPositiveIntegerEnv("ROUTER_CREDIT_COST_CENTS", 2),
    attemptLeaseSeconds,
  });

  const handled = await withCors(handler(req));
  const response = providerTimedOut ? respond(504, { error: "provider_timeout" }) : handled;
  const retryAfterSeconds = attempt.retryAfterSeconds();
  if (retryAfterSeconds !== undefined) {
    response.headers.set("retry-after", String(retryAfterSeconds));
    response.headers.set("access-control-expose-headers", "retry-after");
  }
  return response;
});

async function consumeRateLimit(userId: string): Promise<boolean> {
  const { data, error } = await serviceSupabase.rpc<boolean>("consume_router_rate_limit", {
    target_user: userId,
  });
  if (error !== null) {
    throw new EdgeSharedError("database_error", "Failed to consume router rate limit", { cause: error });
  }
  if (typeof data !== "boolean") {
    throw new EdgeSharedError("invalid_rpc_result", "Router rate limit returned an invalid result");
  }

  return data;
}

function respond(status: number, body: unknown): Response {
  return jsonResponse(status, body, corsHeaders());
}

function readPositiveIntegerEnv(name: string, fallback: number): number {
  const value = Deno.env.get(name);
  if (value === undefined || value.length === 0) {
    return fallback;
  }

  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed) || parsed <= 0) {
    throw new Error(`${name} must be a positive integer`);
  }

  return parsed;
}
