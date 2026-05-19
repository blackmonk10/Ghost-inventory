/// <reference path="../deno.d.ts" />

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders } from "../_shared/cors.ts";

interface EstimateRequest {
  itemId: string;
  name: string;
  category: string;
  condition: string;
}

interface EstimateResponse {
  estimatedValue: number;
  currency: string;
  sampleCount: number;
  source: string;
  checkedAt: string;
}

// Helper function to get eBay OAuth token
async function getEbayAuthToken(): Promise<string> {
  const clientId = Deno.env.get("EBAY_CLIENT_ID");
  const clientSecret = Deno.env.get("EBAY_CLIENT_SECRET");

  if (!clientId || !clientSecret) {
    throw new Error("eBay credentials not configured in Edge Function secrets. Set EBAY_CLIENT_ID and EBAY_CLIENT_SECRET in Supabase Edge Function settings.");
  }

  const auth = btoa(`${clientId}:${clientSecret}`);
  const response = await fetch("https://api.ebay.com/identity/v1/oauth2/token", {
    method: "POST",
    headers: {
      Authorization: `Basic ${auth}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: "grant_type=client_credentials&scope=https://api.ebay.com/oauth/api_scope",
  });

  if (!response.ok) {
    throw new Error(`eBay auth failed: ${response.statusText}`);
  }

  const data = await response.json() as { access_token: string };
  return data.access_token;
}

// Helper function to search eBay listings
async function searchEbayListings(
  token: string,
  query: string,
  limit = 200
): Promise<Array<{ price: number; condition: string }>> {
  const params = new URLSearchParams({
    q: query,
    limit: limit.toString(),
    filter: "buyingOptions:{AUCTION|FIXED_PRICE}",
  });

  const response = await fetch(
    `https://api.ebay.com/buy/browse/v1/item_summary/search?${params}`,
    {
      headers: {
        Authorization: `Bearer ${token}`,
        "X-EBAY-C-MARKETPLACE-ID": "EBAY_US",
      },
    }
  );

  if (!response.ok) {
    throw new Error(`eBay search failed: ${response.statusText}`);
  }

  const data = await response.json() as { itemSummaries?: Array<{ price?: { value?: string }; condition?: string }> };
  return (
    data.itemSummaries?.map((item) => ({
      price: parseFloat(item.price?.value || "0"),
      condition: item.condition || "Used",
    })) || []
  );
}

// Helper function to calculate median without outliers
function medianWithoutOutliers(prices: number[]): number {
  if (prices.length === 0) return 0;
  if (prices.length === 1) return prices[0];

  const sorted = [...prices].sort((a, b) => a - b);
  const q1Index = Math.floor(sorted.length * 0.25);
  const q3Index = Math.floor(sorted.length * 0.75);

  const q1 = sorted[q1Index];
  const q3 = sorted[q3Index];
  const iqr = q3 - q1;

  const filtered = sorted.filter(
    (p) => p >= q1 - 1.5 * iqr && p <= q3 + 1.5 * iqr
  );
  if (filtered.length === 0) return sorted[Math.floor(sorted.length / 2)];

  const mid = Math.floor(filtered.length / 2);
  return filtered.length % 2 === 0
    ? (filtered[mid - 1] + filtered[mid]) / 2
    : filtered[mid];
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { itemId, name, category, condition } = (await req.json()) as EstimateRequest;

    if (!itemId || !name || !category) {
      return new Response(
        JSON.stringify({ error: "Missing required fields" }),
        { status: 400, headers: corsHeaders }
      );
    }

    // Get eBay token
    const token = await getEbayAuthToken();

    // Build search query
    const searchQuery = `${name} ${category}`.substring(0, 100);

    // Search eBay for active listings
    const listings = await searchEbayListings(token, searchQuery);

    if (listings.length === 0) {
      return new Response(
        JSON.stringify({
          estimatedValue: 0,
          currency: "USD",
          sampleCount: 0,
          source: "eBay Browse (no listings found)",
          checkedAt: new Date().toISOString(),
        } as EstimateResponse),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Extract prices
    const prices = listings.map((l) => l.price).filter((p) => p > 0);
    const estimate = medianWithoutOutliers(prices);

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
    const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
    const supabase = createClient(supabaseUrl, supabaseKey);

    // Get user ID from JWT token
    const authHeader = req.headers.get("Authorization") || "";
    const token_jwt = authHeader.replace("Bearer ", "");
    const { data } = await supabase.auth.getUser(token_jwt);
    const userId = data.user?.id;

    if (userId) {
      // Store valuation snapshot
      await supabase.from("valuation_snapshots").insert({
        item_id: itemId,
        user_id: userId,
        estimated_value: estimate,
        currency: "USD",
        sample_count: prices.length,
        source: "eBay Browse",
        checked_at: new Date().toISOString(),
      });

      // Update item with new value
      await supabase
        .from("items")
        .update({
          current_market_value: estimate,
          source: "eBay Browse",
          source_detail: `${prices.length} active listings (USD)`,
          updated_at: new Date().toISOString(),
        })
        .eq("id", itemId)
        .eq("user_id", userId);
    }

    const response: EstimateResponse = {
      estimatedValue: estimate,
      currency: "USD",
      sampleCount: prices.length,
      source: "eBay Browse",
      checkedAt: new Date().toISOString(),
    };

    return new Response(JSON.stringify(response), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({
        error: error instanceof Error ? error.message : "Unknown error",
      }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
