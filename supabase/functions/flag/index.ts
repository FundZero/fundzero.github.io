import bs58 from "npm:bs58@6.0.0";

const MINT = "9rvWtNbpcBhdx3pEM9apkhQKYba7A7D1brwbAKBCpump";
const MIN_USD = 1;
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "apikey, content-type",
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

async function holdingUsd(wallet: string) {
  const rpc = await fetch("https://api.mainnet-beta.solana.com", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "getTokenAccountsByOwner",
      params: [wallet, { mint: MINT }, { encoding: "jsonParsed" }] }),
  }).then((r) => r.json());
  if (rpc.error) throw new Error("Could not read your balance, try again");
  const tokens = rpc.result.value.reduce(
    (sum: number, a: any) => sum + (a.account.data.parsed.info.tokenAmount.uiAmount ?? 0), 0);
  const price = await fetch("https://api.dexscreener.com/latest/dex/tokens/" + MINT).then((r) => r.json());
  const usd = Number(price.pairs?.[0]?.priceUsd);
  if (!usd) throw new Error("Could not read the token price, try again");
  return tokens * usd;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  try {
    const { campaign, wallet, signature, action = "flag" } = await req.json();
    if (action !== "flag" && action !== "cheer") return reply(400, { message: "Unknown action" });
    if (!/^(founder|db:\d{1,9})$/.test(campaign)) return reply(400, { message: "Unknown campaign" });
    const pub = bs58.decode(wallet);
    const key = await crypto.subtle.importKey("raw", pub, { name: "Ed25519" }, false, ["verify"]);
    const message = new TextEncoder().encode((action === "flag" ? "FundZero spam flag" : "FundZero support") + "\ncampaign: " + campaign);
    const sig = Uint8Array.from(atob(signature), (c) => c.charCodeAt(0));
    if (!(await crypto.subtle.verify("Ed25519", key, sig, message))) return reply(401, { message: "Bad signature" });
    if (action === "flag" && (await holdingUsd(wallet)) < MIN_USD) {
      return reply(403, { message: "You need at least 1 USD of $SURGERY in this wallet to flag" });
    }
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const saved = await fetch(Deno.env.get("SUPABASE_URL") + "/rest/v1/" + (action === "flag" ? "flags" : "cheers"), {
      method: "POST",
      headers: { apikey: service, Authorization: "Bearer " + service, "Content-Type": "application/json" },
      body: JSON.stringify({ campaign, wallet }),
    });
    if (saved.status === 409) return reply(409, { message: "You already did this for this campaign" });
    if (!saved.ok) throw new Error("Could not save it");
    return reply(200, { ok: true });
  } catch (e) {
    return reply(400, { message: (e as Error).message });
  }
});
