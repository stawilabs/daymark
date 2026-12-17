// Exchanges an Antinvestor access token for a short-lived Supabase JWT.
//
// The app never sees its Antinvestor access token: the auth runtime
// attaches it (Bearer, or DPoP with a proof) to this request. We verify it
// against the issuer's JWKS, check any DPoP binding, and mint a Supabase
// token with sub = profile_id and role = authenticated, so RLS can use
// public.current_profile_id().
//
// Secrets (supabase secrets set ...):
//   ANTINVESTOR_ISSUER       e.g. https://oauth2.stawi.org
//   ANTINVESTOR_AUDIENCE     optional, comma separated accepted audiences
//   DAYMARK_JWT_PRIVATE_JWK  preferred: private JWK (ES256/RS256, with kid)
//                            imported into the project's JWT signing keys
//   DAYMARK_JWT_SECRET       fallback: the project's legacy HS256 JWT secret
//   DAYMARK_TOKEN_TTL        optional seconds, default 900
//
// Deploy with verify_jwt = false (see supabase/config.toml): the incoming
// token is not a Supabase token.

import {
  calculateJwkThumbprint,
  createRemoteJWKSet,
  decodeProtectedHeader,
  importJWK,
  type JWK,
  type JWTPayload,
  jwtVerify,
  SignJWT,
} from "jsr:@panva/jose@6";

const maxProofAgeSeconds = 300;

type Signer = { key: CryptoKey | Uint8Array; alg: string; kid?: string };

export async function createHandler(env: (name: string) => string | undefined) {
  const required = (name: string) => {
    const value = env(name);
    if (!value) throw new Error(`${name} is not set`);
    return value;
  };
  const issuer = required("ANTINVESTOR_ISSUER").replace(/\/$/, "");
  const audiences = (env("ANTINVESTOR_AUDIENCE") ?? "")
    .split(",").map((a) => a.trim()).filter(Boolean);
  const ttlSeconds = Number(env("DAYMARK_TOKEN_TTL") ?? "900");

  let jwks: ReturnType<typeof createRemoteJWKSet> | undefined;
  const issuerKeys = async () => {
    if (!jwks) {
      const res = await fetch(`${issuer}/.well-known/openid-configuration`);
      if (!res.ok) throw new Error(`discovery failed: ${res.status}`);
      const { jwks_uri } = await res.json();
      jwks = createRemoteJWKSet(new URL(jwks_uri));
    }
    return jwks;
  };

  let signer: Signer;
  const privateJwk = env("DAYMARK_JWT_PRIVATE_JWK");
  if (privateJwk) {
    const parsed = JSON.parse(privateJwk) as JWK;
    const alg = parsed.alg ?? (parsed.kty === "EC" ? "ES256" : "RS256");
    signer = { key: (await importJWK(parsed, alg)) as CryptoKey, alg, kid: parsed.kid };
  } else {
    signer = { key: new TextEncoder().encode(required("DAYMARK_JWT_SECRET")), alg: "HS256" };
  }

  return async (req: Request): Promise<Response> => {
    if (req.method === "OPTIONS") return new Response(null, { headers: cors });
    if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

    const auth = req.headers.get("authorization") ?? "";
    const [scheme, token] = auth.split(" ", 2);
    if (!token || !/^(bearer|dpop)$/i.test(scheme)) {
      return json({ error: "missing_token" }, 401);
    }

    let claims: JWTPayload;
    try {
      ({ payload: claims } = await jwtVerify(token, await issuerKeys(), {
        issuer: [issuer, `${issuer}/`],
        audience: audiences.length ? audiences : undefined,
      }));
    } catch (err) {
      return json({ error: "invalid_token", detail: String(err) }, 401);
    }

    const cnf = claims.cnf as { jkt?: string } | undefined;
    if (scheme.toLowerCase() === "dpop" || cnf?.jkt) {
      const problem = await verifyDpop(req, token, cnf?.jkt);
      if (problem) return json({ error: "invalid_dpop_proof", detail: problem }, 401);
    }

    const profileId = (claims.profile_id as string | undefined) ?? claims.sub;
    if (!profileId) return json({ error: "missing_profile_id" }, 401);

    const now = Math.floor(Date.now() / 1000);
    const exp = Math.min(now + ttlSeconds, claims.exp ?? now + ttlSeconds);
    const header: { alg: string; typ: string; kid?: string } = { alg: signer.alg, typ: "JWT" };
    if (signer.kid) header.kid = signer.kid;

    const accessToken = await new SignJWT({
      role: "authenticated",
      profile_id: profileId,
      tenant_id: claims.tenant_id,
      partition_id: claims.partition_id,
    })
      .setProtectedHeader(header)
      .setSubject(profileId)
      .setAudience("authenticated")
      .setIssuer("daymark-exchange")
      .setIssuedAt(now)
      .setExpirationTime(exp)
      .sign(signer.key);

    return json({ access_token: accessToken, expires_at: exp, profile_id: profileId });
  };
}

// RFC 9449 proof checks: signature by the embedded key, method and URL,
// freshness, access token hash, and the key matching the token's binding.
async function verifyDpop(req: Request, token: string, jkt?: string): Promise<string | null> {
  const proof = req.headers.get("dpop");
  if (!proof) return "missing DPoP header";
  try {
    const header = decodeProtectedHeader(proof);
    if (header.typ !== "dpop+jwt" || !header.jwk) return "malformed proof header";
    const key = await importJWK(header.jwk as JWK, header.alg as string);
    const { payload } = await jwtVerify(proof, key, { typ: "dpop+jwt" });

    if (payload.htm !== req.method) return "htm mismatch";
    if (!sameEndpoint(String(payload.htu), req)) return "htu mismatch";
    const iat = payload.iat ?? 0;
    if (Math.abs(Date.now() / 1000 - iat) > maxProofAgeSeconds) return "stale proof";

    const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
    if (payload.ath !== base64url(new Uint8Array(digest))) return "ath mismatch";
    if (jkt && (await calculateJwkThumbprint(header.jwk as JWK)) !== jkt) return "key not bound to token";
    return null;
  } catch (err) {
    return String(err);
  }
}

// The function sits behind Supabase's gateway, so the URL it sees differs
// from the one the client signed; compare the function path only.
function sameEndpoint(htu: string, req: Request): boolean {
  try {
    const signed = new URL(htu).pathname.replace(/\/$/, "");
    const seen = new URL(req.url).pathname.replace(/\/$/, "");
    return signed === seen || signed.endsWith(seen);
  } catch {
    return false;
  }
}

function base64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, dpop, content-type, apikey, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}
