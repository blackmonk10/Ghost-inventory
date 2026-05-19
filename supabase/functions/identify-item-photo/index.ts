const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

type IdentifyRequest = {
  imageBase64?: string;
  fileName?: string;
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const apiKey = Deno.env.get("GOOGLE_VISION_API_KEY");
    if (!apiKey) {
      return json({ configured: false });
    }

    const body = (await req.json()) as IdentifyRequest;
    if (!body.imageBase64) {
      return json({ configured: true, error: "imageBase64 is required." }, 400);
    }

    const response = await fetch(
      `https://vision.googleapis.com/v1/images:annotate?key=${apiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          requests: [
            {
              image: { content: body.imageBase64 },
              features: [{ type: "LABEL_DETECTION", maxResults: 8 }],
            },
          ],
        }),
      },
    );
    const data = await response.json();
    if (!response.ok) {
      throw new Error(data.error?.message ?? "Google Vision request failed.");
    }

    const labels = labelsFromVision(data);
    return json({
      configured: true,
      name: labels[0] ?? fileNameGuess(body.fileName),
      category: categoryForLabels(labels),
      condition: "Used",
    });
  } catch (error) {
    return json({ configured: true, error: errorMessage(error) }, 500);
  }
});

function labelsFromVision(data: Record<string, unknown>) {
  const responses = Array.isArray(data.responses) ? data.responses : [];
  const first = responses[0] as Record<string, unknown> | undefined;
  const annotations = Array.isArray(first?.labelAnnotations)
    ? first.labelAnnotations
    : [];

  return annotations
    .map((annotation) => {
      const row = annotation as Record<string, unknown>;
      return typeof row.description === "string" ? row.description.trim() : "";
    })
    .filter(Boolean);
}

function categoryForLabels(labels: string[]) {
  const text = labels.join(" ").toLowerCase();
  if (/(shoe|sneaker|footwear|boot)/.test(text)) {
    return "Sneakers";
  }
  if (/(laptop|computer|phone|camera|electronics|keyboard)/.test(text)) {
    return "Electronics";
  }
  if (/(headphone|speaker|audio)/.test(text)) {
    return "Audio";
  }
  if (/(clothing|shirt|jacket|coat|pants|apparel|fashion)/.test(text)) {
    return "Apparel";
  }

  return "Imported";
}

function fileNameGuess(fileName?: string) {
  if (!fileName) {
    return "Photo item";
  }

  return fileName
    .replace(/\.[^.]+$/, "")
    .replace(/[-_]+/g, " ")
    .trim() || "Photo item";
}

function errorMessage(error: unknown) {
  return error instanceof Error ? error.message : "Photo identification failed.";
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
