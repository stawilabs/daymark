import { assert, assertEquals } from "jsr:@std/assert@1";
import { calculateJwkThumbprint, exportJWK, generateKeyPair, jwtVerify, SignJWT } from "jsr:@panva/jose@6";
import { createHandler } from "./handler.ts";

const SECRET = "test-secret-at-least-32-characters-long!!";
const FN_URL = "https://project.supabase.co/functions/v1/exchange-token";

// A fake Antinvestor issuer serving discovery and JWKS.
const issuerKeys = await generateKeyPair("RS256", { extractable: true });
const issuerJwk = { ...(await exportJWK(issuerKeys.publicKey)), kid: "issuer-1", alg: "RS256" };
let ISSUER = "";
const server: Deno.HttpServer<Deno.NetAddr> = Deno.serve(
  { port: 0, onListen() {} },
  (req: Request): Response => {
    const url = new URL(req.url);
    if (url.pathname === "/.well-known/openid-configuration") {
      return Response.json({ issuer: ISSUER, jwks_uri: `${ISSUER}/jwks.json` });
    }
    return Response.json({ keys: [issuerJwk] });
  },
);
ISSUER = `http://localhost:${server.addr.port}`;

const handler = await createHandler((name) =>
  ({ ANTINVESTOR_ISSUER: ISSUER, DAYMARK_JWT_SECRET: SECRET } as Record<string, string>)[name]
);

function issue(claims: Record<string, unknown>, key = issuerKeys.privateKey, iss = ISSUER) {
  return new SignJWT(claims)
    .setProtectedHeader({ alg: "RS256", kid: "issuer-1" })
    .setIssuer(iss)
    .setSubject("d1profile0001")
    .setIssuedAt()
    .setExpirationTime("1h")
    .sign(key);
}

async function dpopProof(
  key: CryptoKeyPair,
  token: string,
  overrides: Record<string, unknown> = {},
) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  const ath = btoa(String.fromCharCode(...new Uint8Array(digest)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  return new SignJWT({ htm: "POST", htu: FN_URL, ath, jti: crypto.randomUUID(), ...overrides })
    .setProtectedHeader({ alg: "ES256", typ: "dpop+jwt", jwk: await exportJWK(key.publicKey) })
    .setIssuedAt()
    .sign(key.privateKey);
}

function call(headers: Record<string, string>) {
  return handler(new Request(FN_URL, { method: "POST", headers }));
}

Deno.test("bearer token is exchanged for a Supabase token keyed on profile_id", async () => {
  const token = await issue({ profile_id: "d1profile0001", tenant_id: "t1" });
  const res = await call({ authorization: `Bearer ${token}` });
  assertEquals(res.status, 200);
  const body = await res.json();
  const { payload } = await jwtVerify(body.access_token, new TextEncoder().encode(SECRET), {
    audience: "authenticated",
  });
  assertEquals(payload.sub, "d1profile0001");
  assertEquals(payload.role, "authenticated");
  assert((payload.exp ?? 0) - Math.floor(Date.now() / 1000) <= 900);
});

Deno.test("token from another issuer is rejected", async () => {
  const token = await issue({}, issuerKeys.privateKey, "https://evil.example");
  assertEquals((await call({ authorization: `Bearer ${token}` })).status, 401);
});

Deno.test("token signed by an unknown key is rejected", async () => {
  const other = await generateKeyPair("RS256");
  const token = await issue({}, other.privateKey);
  assertEquals((await call({ authorization: `Bearer ${token}` })).status, 401);
});

Deno.test("missing token is rejected", async () => {
  assertEquals((await call({})).status, 401);
});

Deno.test("DPoP-bound token with a valid proof is accepted", async () => {
  const dpopKey = await generateKeyPair("ES256", { extractable: true });
  const jkt = await calculateJwkThumbprint(await exportJWK(dpopKey.publicKey));
  const token = await issue({ cnf: { jkt } });
  const res = await call({ authorization: `DPoP ${token}`, dpop: await dpopProof(dpopKey, token) });
  assertEquals(res.status, 200);
});

Deno.test("DPoP-bound token without a proof is rejected, even as Bearer", async () => {
  const dpopKey = await generateKeyPair("ES256", { extractable: true });
  const jkt = await calculateJwkThumbprint(await exportJWK(dpopKey.publicKey));
  const token = await issue({ cnf: { jkt } });
  assertEquals((await call({ authorization: `Bearer ${token}` })).status, 401);
});

Deno.test("DPoP proof from a different key is rejected", async () => {
  const bound = await generateKeyPair("ES256", { extractable: true });
  const attacker = await generateKeyPair("ES256", { extractable: true });
  const jkt = await calculateJwkThumbprint(await exportJWK(bound.publicKey));
  const token = await issue({ cnf: { jkt } });
  const res = await call({ authorization: `DPoP ${token}`, dpop: await dpopProof(attacker, token) });
  assertEquals(res.status, 401);
});

Deno.test("DPoP proof for another endpoint is rejected", async () => {
  const dpopKey = await generateKeyPair("ES256", { extractable: true });
  const jkt = await calculateJwkThumbprint(await exportJWK(dpopKey.publicKey));
  const token = await issue({ cnf: { jkt } });
  const proof = await dpopProof(dpopKey, token, { htu: "https://project.supabase.co/rest/v1/entries" });
  assertEquals((await call({ authorization: `DPoP ${token}`, dpop: proof })).status, 401);
});

Deno.test({
  name: "shutdown",
  fn: () => server.shutdown(),
  sanitizeOps: false,
  sanitizeResources: false,
});
