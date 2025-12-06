import { serve } from "https://deno.land/std@0.208.0/http/server.ts";

const GEMINI_MODEL = Deno.env.get("GEMINI_MODEL") ?? "gemini-2.0-flash-exp";
const GEMINI_API_KEY = Deno.env.get("GEMINI_API_KEY");
const GEMINI_URL = `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent`;

if (!GEMINI_API_KEY) {
  console.error("Missing GEMINI_API_KEY secret");
}

function jsonResponse(body: unknown, init: ResponseInit = {}) {
  return new Response(JSON.stringify(body), {
    headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Headers":
        "authorization, x-client-info, apikey, content-type",
    },
    ...init,
  });
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers":
          "authorization, x-client-info, apikey, content-type",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
      },
    });
  }

  if (!GEMINI_API_KEY) {
    return jsonResponse(
      { error: "Gemini API key not configured" },
      { status: 500 },
    );
  }

  try {
    const body = await req.json();
    const prompt = (body?.prompt ?? "").toString().trim();
    const history = Array.isArray(body?.history) ? body.history : [];

    if (!prompt) {
      return jsonResponse({ error: "Prompt is required" }, { status: 400 });
    }

    const contents = [
      ...history,
      {
        role: "user",
        parts: [{ text: prompt }],
      },
    ];

    const geminiRes = await fetch(`${GEMINI_URL}?key=${GEMINI_API_KEY}`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        contents,
      }),
    });

    if (!geminiRes.ok) {
      const error = await geminiRes.json().catch(() => ({}));
      return jsonResponse(
        { error: "Gemini request failed", details: error },
        { status: geminiRes.status },
      );
    }

    const data = await geminiRes.json();
    const text =
      data?.candidates?.[0]?.content?.parts?.[0]?.text ??
      data?.candidates?.[0]?.output ??
      "";

    return jsonResponse({
      text,
      raw: data,
    });
  } catch (error) {
    console.error("Gemini function error", error);
    return jsonResponse(
      { error: "Unexpected error", details: String(error) },
      { status: 500 },
    );
  }
});
