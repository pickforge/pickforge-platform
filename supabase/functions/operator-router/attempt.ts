import { providerTimeoutMs } from "./provider.ts";

const MIN_LEASE_SECONDS = 10;
const MAX_LEASE_SECONDS = 120;
const UNAVAILABLE_RETRY_SECONDS = 5;

/** Keeps the provider timeout above zero and below the 150 s Edge Runtime idle limit. */
export function boundLeaseSeconds(seconds: number): number {
  return Math.min(Math.max(seconds, MIN_LEASE_SECONDS), MAX_LEASE_SECONDS);
}

interface RpcResult<T> {
  data: T | null;
  error: { code?: string; message: string } | null;
}

type Rpc = <T>(fn: string, args?: Record<string, unknown>) => PromiseLike<RpcResult<T>>;

/**
 * Wraps the claim RPCs for one request. It claims with a token and sends it
 * again when the attempt completes or fails, so a late request cannot change a
 * newer claim, and measures the lease from before the claim was sent. Without
 * the claim token migration it claims nothing and `finish` answers 503.
 */
export function trackAttempt(callRpc: Rpc, leaseSeconds: number) {
  const claimToken = crypto.randomUUID();
  let claimSentAt = 0;
  let claimReceivedAt = 0;
  let retryAfterSeconds: number | undefined;
  let unavailable = false;

  async function rpc<T>(fn: string, args?: Record<string, unknown>): Promise<RpcResult<T>> {
    if (fn === "router_attempt_claim") {
      claimSentAt = performance.now();
      const result = await callRpc<T>(fn, { ...args, new_claim_token: claimToken });
      claimReceivedAt = performance.now();
      if (result.error?.code === "PGRST202") {
        // The claim token migration is not applied, or PostgREST has not reloaded
        // its schema. A claim without a token could be released by another caller.
        unavailable = true;
        retryAfterSeconds = UNAVAILABLE_RETRY_SECONDS;
      }
      return result;
    }
    const fencedArgs = { ...args, expected_claim_token: claimToken };
    if (fn === "router_attempt_complete") {
      return callRpc(fn, fencedArgs);
    }
    if (fn === "router_attempt_fail") {
      // The lease started before the claim answer arrived, so it is over by then.
      const leaseLeftMs = () => claimReceivedAt + leaseSeconds * 1000 - performance.now();
      const waitForLease = () => Math.max(1, Math.ceil(leaseLeftMs() / 1000));
      try {
        const result = await callRpc<T>(fn, fencedArgs);
        if (result.error !== null) {
          retryAfterSeconds = waitForLease();
        } else if (result.data === false) {
          // A newer claim owns the key and may hold it for a full lease.
          retryAfterSeconds = leaseSeconds;
        }
        return result;
      } catch (error) {
        retryAfterSeconds = waitForLease();
        throw error;
      }
    }
    return callRpc(fn, args);
  }

  return {
    rpc,
    providerTimeLeftMs: () =>
      Math.floor(claimSentAt + providerTimeoutMs(leaseSeconds) - performance.now()),
    /** Adds `Retry-After` when an immediate retry would fail, and answers 503 if no claim could be made. */
    finish(handled: Response): Response {
      const response = unavailable
        ? new Response(JSON.stringify({ error: "hosted_routing_unavailable" }), {
            status: 503,
            headers: handled.headers,
          })
        : handled;
      if (retryAfterSeconds !== undefined) {
        response.headers.set("retry-after", String(retryAfterSeconds));
        response.headers.set("access-control-expose-headers", "retry-after");
      }
      return response;
    },
  };
}
