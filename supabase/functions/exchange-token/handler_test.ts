import { assert, assertEquals } from "jsr:@std/assert@1";
import { calculateJwkThumbprint, exportJWK, generateKeyPair, jwtVerify, SignJWT } from "jsr:@panva/jose@6";
import { createHandler } from "./handler.ts";

const SECRET = "test-secret-at-least-32-characters-long!!";
const FN_URL = "https://project.supabase.co/functions/v1/exchange-token";

// A fake Antinvestor issuer serving discovery and JWKS. Like the real one
// (discovery at oauth2.stawi.org, iss = https://stawi.org), the issuer it
// declares differs from the host that serves its metadata.
const DECLARED_ISSUER = "https://issuer.example";
const CLIENT_ID = "daymark-client";
const issuerKeys = await generateKeyPair("RS256", { extractable: true });
const issuerJwk = { ...(await exportJWK(issuerKeys.publicKey)), kid: "issuer-1", alg: "RS256" };
let ISSUER = "";
const server: Deno.HttpServer<Deno.NetAddr> = Deno.serve(
  { port: 0, onListen() {} },
  (req: Request): Response => {
    const url = new URL(req.url);
    if (url.pathname === "/.well-known/openid-configuration") {
      return Response.json({ issuer: DECLARED_ISSUER, jwks_uri: `${ISSUER}/jwks.json` });
    }
    return Response.json({ keys: [issuerJwk] });
  },
);
ISSUER = `http://localhost:${server.addr.port}`;

const ENV: Record<string, string> = {
  ANTINVESTOR_ISSUER: "",
  ANTINVESTOR_CLIENT_IDS: `other-app-we-trust, ${CLIENT_ID}`,
  DAYMARK_JWT_SECRET: SECRET,
};
ENV.ANTINVESTOR_ISSUER = ISSUER;
const handler = await createHandler((name) => ENV[name]);

function issue(claims: Record<string, unknown>, key = issuerKeys.privateKey, iss = DECLARED_ISSUER) {
  return new SignJWT({ client_id: CLIENT_ID, ...claims })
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

Deno.test("token issued to another OAuth client is rejected", async () => {
  const token = await issue({ client_id: "some-other-app" });
  const res = await call({ authorization: `Bearer ${token}` });
  assertEquals(res.status, 401);
  assertEquals((await res.json()).error, "wrong_client");
});

Deno.test("token without a client_id (an ID token) is rejected", async () => {
  const token = await issue({ client_id: undefined, aud: CLIENT_ID });
  const res = await call({ authorization: `Bearer ${token}` });
  assertEquals(res.status, 401);
  assertEquals((await res.json()).error, "wrong_client");
});

Deno.test("startup fails without accepted client ids", async () => {
  let failed = false;
  try {
    await createHandler((name) => ({ ...ENV, ANTINVESTOR_CLIENT_IDS: " , " })[name]);
  } catch {
    failed = true;
  }
  assert(failed, "createHandler must refuse to start without ANTINVESTOR_CLIENT_IDS");
});

Deno.test("token claiming the metadata host as issuer is rejected", async () => {
  const token = await issue({}, issuerKeys.privateKey, ISSUER);
  assertEquals((await call({ authorization: `Bearer ${token}` })).status, 401);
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
