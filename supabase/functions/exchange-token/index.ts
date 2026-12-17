import { createHandler } from "./handler.ts";

Deno.serve(await createHandler((name) => Deno.env.get(name)));
