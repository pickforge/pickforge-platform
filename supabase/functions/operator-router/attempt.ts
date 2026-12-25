import { providerTimeoutMs } from "./provider.ts";

const MIN_LEASE_SECONDS = 10;
const MAX_LEASE_SECONDS = 120;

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
 * newer claim, and measures the lease from before the claim was sent.
 */
export function trackAttempt(callRpc: Rpc, leaseSeconds: number) {
  let claimToken: string | undefined;
  let claimSentAt = 0;
  let claimReceivedAt = 0;
  let retryAfterSeconds: number | undefined;

  async function rpc<T>(fn: string, args?: Record<string, unknown>): Promise<RpcResult<T>> {
    if (fn === "router_attempt_claim") {
      claimSentAt = performance.now();
      claimToken = crypto.randomUUID();
      let result = await callRpc<T>(fn, { ...args, new_claim_token: claimToken });
      if (result.error?.code === "PGRST202") {
        // PostgREST does not know the overload: the claim token migration is not applied yet.
        claimToken = undefined;
        result = await callRpc<T>(fn, args);
      }
      claimReceivedAt = performance.now();
      return result;
    }
    // A claim made without a token can only be changed by the original RPCs.
    const fencedArgs = claimToken === undefined ? args : { ...args, expected_claim_token: claimToken };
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
    /** Set only when the claim was not released, so an immediate retry would get 409. */
    retryAfterSeconds: () => retryAfterSeconds,
  };
}
